import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sd_lite/main.dart';

void main() {
  group('ZUNO shared app utilities', () {
    test('missing timestamps are presented as now', () {
      expect(relativeTime(null), 'الآن');
    });

    test('recent timestamps are formatted in minutes', () {
      final fiveMinutesAgo =
          Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 5)));
      expect(relativeTime(fiveMinutesAgo), 'منذ 5 دقيقة');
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
