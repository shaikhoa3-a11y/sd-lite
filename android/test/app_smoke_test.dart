import 'package:flutter_test/flutter_test.dart';
import 'package:sd_lite/main.dart';

void main() {
  test('relativeTime handles a missing timestamp', () {
    expect(relativeTime(null), 'الآن');
  });
}
