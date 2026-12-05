import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'api/cookie_store.dart';
import 'api/sinbad_api.dart';
import 'app.dart';
import 'config.dart';
import 'screens/turnstile_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    SinbadApp(
      api: SinbadApi(
        baseUrl: AppConfig.baseUrl,
        client: http.Client(),
        cookies: SecureCookieStore(),
      ),
      solveCaptcha: AppConfig.turnstileSiteKey.isEmpty
          ? null
          : (context) => showTurnstile(
              context,
              siteKey: AppConfig.turnstileSiteKey,
              origin: AppConfig.baseUrl,
            ),
    ),
  );
}
