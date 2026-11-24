import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/domain/calendar.dart';

import '../data/data_fixtures.dart';

void main() {
  test('Kasım 2026 pazartesi başlayan ızgarada doğru dizilir', () {
    final nov = buildMonthGrid(2026, 11, [attemptOn('a', '2026-11-23')]);
    expect(nov.take(6).every((c) => c == null), isTrue);
    expect(nov[6]?.date, '2026-11-01');
    expect(nov.whereType<CalendarCell>(), hasLength(30));
    expect(
      nov.firstWhere((c) => c?.date == '2026-11-23')?.attempts,
      hasLength(1),
    );
  });

  test('başka aydaki deneme ızgaraya girmez', () {
    final nov = buildMonthGrid(2026, 11, [attemptOn('a', '2026-10-23')]);
    expect(
      nov.whereType<CalendarCell>().every((c) => c.attempts.isEmpty),
      isTrue,
    );
  });

  test('denemeler aylara gruplanır ve sıra korunur', () {
    final groups = groupAttemptsByMonth([
      attemptOn('c', '2026-11-20'),
      attemptOn('b', '2026-11-02'),
      attemptOn('a', '2026-10-30'),
    ]);
    expect(groups.map((g) => g.monthKey), ['2026-11', '2026-10']);
    expect(groups.first.attempts.map((a) => a.id), ['c', 'b']);
  });
}
