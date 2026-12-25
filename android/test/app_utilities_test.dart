import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sd_lite/main.dart';
import 'package:sd_lite/config.dart';

void main() {
  group('ZUNO shared app utilities', () {
    test('backend endpoint never ships the placeholder host', () {
      expect(AppConfig.apiBaseUrl, isNot(contains('YOUR_API_HOST')));
    });


    test('backend endpoint rejects non-HTTPS and hostless URLs', () {
      expect(AppConfig.isValidApiBaseUrl('http://api.example.com'), isFalse);
      expect(AppConfig.isValidApiBaseUrl('https:///functions'), isFalse);
    });

    test('backend endpoint rejects embedded credentials and URL parameters', () {
      expect(AppConfig.isValidApiBaseUrl('https://user:pass@example.com/api'), isFalse);
      expect(AppConfig.isValidApiBaseUrl('https://example.com/api?token=x'), isFalse);
      expect(AppConfig.isValidApiBaseUrl('https://example.com/api#section'), isFalse);
    });

    test('backend endpoint rejects whitespace and accepts a clean HTTPS URL', () {
      expect(AppConfig.isValidApiBaseUrl('https://example.com/api path'), isFalse);
      expect(AppConfig.isValidApiBaseUrl('https://example.com/functions/v1'), isTrue);
    });

    test('backend endpoint rejects backslashes and invalid ports', () {
      expect(
        AppConfig.isValidApiBaseUrl(
          'https://example.com${String.fromCharCode(92)}api',
        ),
        isFalse,
      );
      expect(AppConfig.isValidApiBaseUrl('https://example.com:0/api'), isFalse);
      expect(AppConfig.isValidApiBaseUrl('https://example.com:99999/api'), isFalse);
      expect(AppConfig.isValidApiBaseUrl('https://example.com:443/api'), isTrue);
    });

    test('backend endpoint rejects ASCII control characters', () {
      expect(
        AppConfig.isValidApiBaseUrl(
          'https://example.com/api${String.fromCharCode(127)}',
        ),
        isFalse,
      );
      expect(
        AppConfig.isValidApiBaseUrl(
          'https://example.com/api${String.fromCharCode(133)}',
        ),
        isFalse,
      );
    });

    test('backend endpoint uses HTTPS', () {
      expect(Uri.parse(AppConfig.apiBaseUrl).scheme, 'https');
      expect(AppConfig.hasApiBaseUrl, isTrue);
    });

    test('mobile client uses a publishable Supabase key, not an empty value', () {
      expect(AppConfig.supabasePublishableKey, startsWith('sb_publishable_'));
      expect(AppConfig.supabasePublishableKey.trim(), isNotEmpty);
    });
    test('rejected friend requests can be sent again', () {
      expect(canRetryFriendRequest('rejected'), isTrue);
    });

    test('pending and accepted friend requests cannot be resent', () {
      expect(canRetryFriendRequest('pending'), isFalse);
      expect(canRetryFriendRequest('accepted'), isFalse);
    });

    test('unknown friend request states are not treated as retryable', () {
      expect(canRetryFriendRequest('processing'), isFalse);
      expect(canRetryFriendRequest('cancelled'), isFalse);
    });

    test('a new friend request can be sent when no prior request exists', () {
      expect(canRetryFriendRequest(null), isTrue);
    });

    test('missing timestamps are presented as now', () {
      expect(relativeTime(null), 'الآن');
    });

    test('recent timestamps are formatted in minutes', () {
      final fiveMinutesAgo =
          Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 5)));
      expect(relativeTime(fiveMinutesAgo), 'منذ 5 دقيقة');
    });


    test('timestamps within a day are formatted in hours', () {
      final twoHoursAgo =
          Timestamp.fromDate(DateTime.now().subtract(const Duration(hours: 2)));
      expect(relativeTime(twoHoursAgo), 'منذ 2 ساعة');
    });

    test('timestamps within a week are formatted in days', () {
      final threeDaysAgo =
          Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 3)));
      expect(relativeTime(threeDaysAgo), 'منذ 3 يوم');
    });

    test('older timestamps are formatted as a calendar date', () {
      final oldDate = DateTime.now().subtract(const Duration(days: 8));
      final expected = '${oldDate.day}/${oldDate.month}/${oldDate.year}';
      expect(relativeTime(Timestamp.fromDate(oldDate)), expected);
    });

    test('post reaction identifiers are unique', () {
      final ids = postReactions.map((reaction) => reaction['id']).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('post reaction identifiers are non-empty strings', () {
      for (final reaction in postReactions) {
        expect(reaction['id'], isA<String>());
        expect((reaction['id'] as String).isNotEmpty, isTrue);
      }
    });
  });
}
