import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/shared/format.dart';

void main() {
  test('net Türkçe ondalıkla yazılır', () {
    expect(formatNet(67.75), '67,75');
    expect(formatNet(30), '30');
    expect(formatNet(-1), '-1');
  });

  test('değişim işaretiyle yazılır', () {
    expect(formatDelta(2.5), '+2,5');
    expect(formatDelta(-1.25), '−1,25');
    expect(formatDelta(0), '0');
    expect(formatDelta(null), '—');
  });

  test('Türkçe alfabe sırası kullanılır', () {
    expect(['Zar', 'Çember', 'Cebir']..sort(compareTr), [
      'Cebir',
      'Çember',
      'Zar',
    ]);
    expect(['İnkılap', 'Isı', 'Hücre']..sort(compareTr), [
      'Hücre',
      'Isı',
      'İnkılap',
    ]);
  });
}
