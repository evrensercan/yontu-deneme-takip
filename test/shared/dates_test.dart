import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/shared/dates.dart';

void main() {
  test('gece saatinde de yerel gün korunur', () {
    expect(toLocalDateString(DateTime(2026, 11, 23, 23, 45)), '2026-11-23');
  });

  test('ay ve gün iki haneye tamamlanır', () {
    expect(toLocalDateString(DateTime(2027, 1, 5)), '2027-01-05');
  });
}
