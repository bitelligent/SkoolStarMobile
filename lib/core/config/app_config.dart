/// Build-time configuration.
///
/// Override per environment without touching code:
/// `flutter run --dart-define=API_BASE_URL=https://api.example.com`
class AppConfig {
  AppConfig._();

  /// Origin of the SkoolzStar API (no trailing slash, no `/api` suffix: every
  /// path in `ApiEndpoints` already starts with `/api/`).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://app.skoolzstar.com',
  );

  /// Where accounts with a role the mobile app does not cover (client admin,
  /// institute admin, …) are sent. Override per environment with
  /// `--dart-define=WEB_APP_URL=...`.
  static const String webAppUrl = String.fromEnvironment(
    'WEB_APP_URL',
    defaultValue: 'https://app.skoolzstar.com',
  );

  static const Duration requestTimeout = Duration(seconds: 30);
}
