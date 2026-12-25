class AppConfig {
  // Supply the deployed HTTPS API URL at build time:
  // flutter build apk --dart-define=ZUNO_API_BASE_URL=https://api.example.com
  // Keep empty until the backend is deployed; never ship a fake host.
  static const apiBaseUrl = String.fromEnvironment(
    'ZUNO_API_BASE_URL',
    defaultValue: '',
  );

  static bool get hasApiBaseUrl => apiBaseUrl.startsWith('https://');
}
