/// Build-time settings. Defaults point at the deployed API (the only environment today).
///
/// Against a local `pnpm dev` (captcha off), run:
/// `flutter run --dart-define=API_BASE_URL=http://localhost:5173 --dart-define=TURNSTILE_SITE_KEY=`
class AppConfig {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://sinbad.khangaljargal.workers.dev',
  );

  /// Public Turnstile site key ("Sinbad sign-in codes", from sinbad-app `.env.production`).
  /// Empty means no captcha, for a local API that has it off.
  static const turnstileSiteKey = String.fromEnvironment(
    'TURNSTILE_SITE_KEY',
    defaultValue: '0x4AAAAAAGNMEH44M7GmZH3s',
  );
}
