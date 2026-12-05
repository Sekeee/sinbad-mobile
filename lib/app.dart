import 'package:flutter/material.dart';

import 'api/sinbad_api.dart';
import 'screens/login_screen.dart';
import 'screens/trips_screen.dart';
import 'theme/sb.dart';

/// Signed in → My trips; otherwise → Login. The role (guide or traveler) will decide more screens later.
class SinbadApp extends StatefulWidget {
  const SinbadApp({super.key, required this.api, this.solveCaptcha});

  final SinbadApi api;
  final CaptchaSolver? solveCaptcha;

  @override
  State<SinbadApp> createState() => _SinbadAppState();
}

class _SinbadAppState extends State<SinbadApp> {
  /// null while we read the saved session.
  bool? _signedIn;

  @override
  void initState() {
    super.initState();
    widget.api.hasSession().then((value) {
      if (mounted) setState(() => _signedIn = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget home = switch (_signedIn) {
      null => const Scaffold(body: Center(child: CircularProgressIndicator())),
      true => TripsScreen(
        api: widget.api,
        onSignedOut: () => setState(() => _signedIn = false),
      ),
      false => LoginScreen(
        api: widget.api,
        solveCaptcha: widget.solveCaptcha,
        onSignedIn: () => setState(() => _signedIn = true),
      ),
    };
    return MaterialApp(title: 'Sinbad', theme: Sb.theme(), home: home);
  }
}
