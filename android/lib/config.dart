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

  static bool isValidApiBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.port >= 1 &&
        uri.port <= 65535 &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        !value.contains(String.fromCharCode(92)) &&
        !RegExp(r'[\u007f-\u009f]').hasMatch(value) &&
        value.codeUnits.every((unit) => unit > 0x20);
  }

  static bool get hasApiBaseUrl => isValidApiBaseUrl(apiBaseUrl);
}
