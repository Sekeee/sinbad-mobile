import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/sinbad_api.dart';
import '../theme/sb.dart';
import 'login_screen.dart' show CaptchaSolver;

/// Check your email (hifi `NoAccess`): the 6-digit code. Sending it signs the person in.
class CodeScreen extends StatefulWidget {
  const CodeScreen({
    super.key,
    required this.api,
    required this.email,
    required this.onSignedIn,
    this.solveCaptcha,
    this.resendAfter = const Duration(seconds: 45),
  });

  final SinbadApi api;
  final String email;
  final VoidCallback onSignedIn;
  final CaptchaSolver? solveCaptcha;

  /// How long to wait before "Resend code" works (the design says 0:45).
  final Duration resendAfter;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  Timer? _ticker;
  late int _secondsLeft = widget.resendAfter.inSeconds;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _ticker?.cancel();
    setState(() => _secondsLeft = widget.resendAfter.inSeconds);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) timer.cancel();
      if (mounted) setState(() => _secondsLeft = _secondsLeft - 1);
    });
  }

  Future<void> _signIn() async {
    final code = _code.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Enter the 6-digit code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.signIn(widget.email, code);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      widget.onSignedIn();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = _messageFor(e));
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = "Couldn't reach Sinbad. Check your connection.",
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _error = null);
    try {
      String? token;
      if (widget.solveCaptcha != null) {
        token = await widget.solveCaptcha!(context);
        if (token == null || !mounted) return;
      }
      await widget.api.requestCode(widget.email, captchaToken: token);
      if (mounted) _startCountdown();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = "Couldn't reach Sinbad. Check your connection.",
        );
      }
    }
  }

  String _messageFor(ApiException e) => switch (e.key) {
    'INVALID_OTP' => "That code isn't right. Check it and try again.",
    'OTP_EXPIRED' => 'That code has expired. Ask for a new one.',
    _ => e.message,
  };

  String get _countdown {
    final s = _secondsLeft.clamp(0, 99 * 60);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Sb.space6,
            Sb.space2,
            Sb.space6,
            Sb.space8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Check your email', style: Sb.display),
              const SizedBox(height: Sb.space2),
              Text.rich(
                TextSpan(
                  style: Sb.muted,
                  children: [
                    const TextSpan(text: 'If '),
                    TextSpan(text: widget.email, style: Sb.bold),
                    const TextSpan(
                      text:
                          " is on an active trip, we've sent a 6-digit code. It expires in 10 minutes.",
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Sb.space6),
              SbField(
                fieldKey: const Key('code'),
                label: 'Code',
                controller: _code,
                codeStyle: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _busy ? null : _signIn(),
                error: _error,
                help: _secondsLeft > 0
                    ? Text('Resend code in $_countdown', style: Sb.captionMuted)
                    : GestureDetector(
                        key: const Key('resend'),
                        onTap: _resend,
                        child: Text(
                          'Resend code',
                          style: Sb.caption.copyWith(
                            color: Sb.sky700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: Sb.space6),
              KeyedSubtree(
                key: const Key('sign-in'),
                child: SbPrimaryButton(
                  label: _busy ? 'Verifying…' : 'Verify',
                  onPressed: _busy ? null : _signIn,
                ),
              ),
              const SizedBox(height: Sb.space6),
              SbCard(
                quiet: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('No email?', style: Sb.smallBold),
                    const SizedBox(height: Sb.space1),
                    const Text(
                      "Check spam. Access opens once your payment is confirmed, so if you haven't paid yet, contact your tour company.",
                      style: Sb.small,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Sb.space6),
              Center(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Text(
                    'Use a different email',
                    style: Sb.small.copyWith(
                      color: Sb.sky700,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
