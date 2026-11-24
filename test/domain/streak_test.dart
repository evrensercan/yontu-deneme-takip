import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/domain/streak.dart';

void main() {
  test('bu hafta deneme yoksa seri bozulmaz', () {
    expect(weeklyStreak(['2026-11-16', '2026-11-09'], '2026-11-23'), 2);
  });

  test('bu haftanın denemesi seriye dahildir', () {
    expect(weeklyStreak(['2026-11-23', '2026-11-16'], '2026-11-23'), 2);
  });

  test('boşluk kalan hafta seriyi bitirir', () {
    expect(weeklyStreak(['2026-11-02'], '2026-11-23'), 0);
    expect(weeklyStreak([], '2026-11-23'), 0);
  });

  test('pazar ve pazartesi aynı haftada sayılır', () {
    expect(weeklyStreak(['2026-11-22', '2026-11-16'], '2026-11-23'), 1);
  });

  test('yaz saati geçişinde haftalar doğru sayılır', () {
    expect(weeklyStreak(['2026-03-30', '2026-03-23'], '2026-03-31'), 2);
  });
}
