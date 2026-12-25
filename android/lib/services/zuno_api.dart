import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config.dart';

class ZunoApi {
  static Uri _uri(String path) {
    final base = AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base$path');
  }

  static Future<Map<String, dynamic>> syncFirebaseSession() async {
    if (!AppConfig.hasApiBaseUrl) {
      throw StateError('ZUNO API URL is not configured.');
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('No signed-in Firebase user.');
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) throw StateError('Could not obtain Firebase ID token.');

    final response = await http
        .post(
          _uri('/zuno-session'),
          headers: {
            'Authorization': 'Bearer $token',
            'apikey': AppConfig.supabasePublishableKey,
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'displayName': user.displayName ?? '',
          }),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError((decoded['error'] ?? 'api_session_failed').toString());
    }
    return decoded;
  }
}
