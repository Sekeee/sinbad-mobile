import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Shows the Cloudflare Turnstile check in a bottom sheet and returns its token, or null when the
/// person closes the sheet. The page is loaded with [origin] as its base URL, so Turnstile sees the
/// hostname the site key is registered for (the API's own host).
Future<String?> showTurnstile(
  BuildContext context, {
  required String siteKey,
  required String origin,
}) => showModalBottomSheet<String>(
  context: context,
  builder: (_) => _TurnstileSheet(siteKey: siteKey, origin: origin),
);

class _TurnstileSheet extends StatefulWidget {
  const _TurnstileSheet({required this.siteKey, required this.origin});

  final String siteKey;
  final String origin;

  @override
  State<_TurnstileSheet> createState() => _TurnstileSheetState();
}

class _TurnstileSheetState extends State<_TurnstileSheet> {
  late final WebViewController _controller;
  bool _done = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel('Captcha', onMessageReceived: _onMessage)
      ..loadHtmlString(_html(widget.siteKey), baseUrl: widget.origin);
  }

  void _onMessage(JavaScriptMessage message) {
    if (_done || !mounted) return;
    final text = message.message;
    if (text.startsWith('token:')) {
      _done = true;
      Navigator.of(context).pop(text.substring('token:'.length));
    } else if (text.startsWith('error:')) {
      setState(
        () => _error = "The check didn't load. Close this and try again.",
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: 220,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                'Quick check before we send your code',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              Expanded(child: WebViewWidget(controller: _controller)),
            ],
          ),
        ),
      ),
    );
  }
}

String _html(String siteKey) =>
    '''
<!doctype html>
<html><head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>html,body{margin:0;height:100%;display:flex;align-items:center;justify-content:center;background:transparent}</style>
<script src="https://challenges.cloudflare.com/turnstile/v0/api.js?onload=onTurnstile" async defer></script>
<script>
function onTurnstile() {
  turnstile.render('#widget', {
    sitekey: ${jsonEncode(siteKey)},
    callback: function (token) { Captcha.postMessage('token:' + token); },
    'error-callback': function (code) { Captcha.postMessage('error:' + code); return true; }
  });
}
</script>
</head><body><div id="widget"></div></body></html>
''';
