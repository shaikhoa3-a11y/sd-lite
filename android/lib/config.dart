class AppConfig {
  // Supabase Edge Function endpoint; authentication is still verified by Firebase.
  static const apiBaseUrl = String.fromEnvironment(
    'ZUNO_API_BASE_URL',
    defaultValue: 'https://txximsjxldrnepsfomur.supabase.co/functions/v1',
  );

  // Public Supabase publishable key. Safe to ship in a mobile client; RLS and
  // the Edge Function's Firebase-token verification enforce authorization.
  static const supabasePublishableKey =
      'sb_publishable_LVBF6fb8cRigBWlI9ejVZA_a16FwFV-';

  static bool get hasApiBaseUrl => apiBaseUrl.startsWith('https://');
}
