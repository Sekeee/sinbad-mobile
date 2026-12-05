import 'package:flutter/material.dart';

import '../api/sinbad_api.dart';
import '../theme/sb.dart';
import 'code_screen.dart';

/// Runs the bot check and returns its token, or null if the person backed out.
typedef CaptchaSolver = Future<String?> Function(BuildContext context);

/// Login (T2, hifi `Login`): the email the tour company has for the person; we send a 6-digit code.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.api,
    required this.onSignedIn,
    this.solveCaptcha,
  });

  final SinbadApi api;
  final VoidCallback onSignedIn;

  /// Null when the API has no captcha (a local one with `CAPTCHA_OFF=1`).
  final CaptchaSolver? solveCaptcha;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter your email address.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      String? token;
      if (widget.solveCaptcha != null) {
        token = await widget.solveCaptcha!(context);
        // Closed the check without finishing it: nothing to send.
        if (token == null) return;
        if (!mounted) return;
      }
      await widget.api.requestCode(email, captchaToken: token);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CodeScreen(
            api: widget.api,
            email: email,
            onSignedIn: widget.onSignedIn,
            solveCaptcha: widget.solveCaptcha,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = "Couldn't reach Sinbad. Check your connection.",
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Sb.space6,
            64,
            Sb.space6,
            Sb.space8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SbLogo(),
              const SizedBox(height: Sb.space6),
              const Text('Sign in', style: Sb.display),
              const SizedBox(height: Sb.space2),
              Text(
                "Use the email your tour company has for you. We'll send you a 6-digit code.",
                style: Sb.muted,
              ),
              const SizedBox(height: Sb.space6),
              SbField(
                fieldKey: const Key('email'),
                label: 'Email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sending ? null : _sendCode(),
                error: _error,
              ),
              const SizedBox(height: Sb.space6),
              KeyedSubtree(
                key: const Key('send-code'),
                child: SbPrimaryButton(
                  label: _sending ? 'Sending…' : 'Send code',
                  onPressed: _sending ? null : _sendCode,
                ),
              ),
              if (widget.solveCaptcha != null) ...[
                const SizedBox(height: Sb.space6),
                Center(
                  child: Text(
                    'Protected by Cloudflare Turnstile',
                    style: Sb.captionMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
