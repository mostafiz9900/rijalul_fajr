/// Centralized environment configuration.
/// Override defaults via `--dart-define` at build/run time if needed:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://gcmzzdaywcvnxqrrfmtt.supabase.co',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_3U-rpuCFUXCFXfs_3pm_Xg_PsUfY3Oj',
  );

  /// Deep-link redirect URL registered in Supabase Auth -> URL Configuration
  /// and in AndroidManifest.xml / Info.plist for Google OAuth on mobile.
  static const String oauthRedirectUrl = String.fromEnvironment(
    'OAUTH_REDIRECT_URL',
    defaultValue: 'io.supabase.rijalulfajr://login-callback/',
  );

  static const int zegoAppId = int.fromEnvironment(
    'ZEGO_APP_ID',
    defaultValue: 0,
  );

  static const String zegoAppSign = String.fromEnvironment(
    'ZEGO_APP_SIGN',
    defaultValue: '',
  );
}
