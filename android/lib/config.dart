class AppConfig {
  // Supabase Edge Function endpoint; authentication is still verified by Firebase.
  static const apiBaseUrl = String.fromEnvironment(
    'ZUNO_API_BASE_URL',
    defaultValue: 'https://txximsjxldrnepsfomur.supabase.co/functions/v1',
  );

  static bool get hasApiBaseUrl => apiBaseUrl.startsWith('https://');
}
