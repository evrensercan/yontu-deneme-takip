import 'models.dart';

class MonthGroup {
  const MonthGroup(this.monthKey, this.attempts);

  /// `YYYY-MM`
  final String monthKey;
  final List<Attempt> attempts;
}

class CalendarCell {
  const CalendarCell(this.date, this.attempts);

  final String date;
  final List<Attempt> attempts;
}

/// Verilen sırayı koruyarak denemeleri aylara ayırır.
List<MonthGroup> groupAttemptsByMonth(List<Attempt> attempts) {
  final groups = <String, List<Attempt>>{};
  for (final attempt in attempts) {
    groups.putIfAbsent(attempt.date.substring(0, 7), () => []).add(attempt);
  }
  return [
    for (final entry in groups.entries) MonthGroup(entry.key, entry.value),
  ];
}

/// Pazartesi başlayan ay ızgarası. Ay öncesi boşluklar null'dır.
List<CalendarCell?> buildMonthGrid(
  int year,
  int month,
  List<Attempt> attempts,
) {
  final leading = DateTime.utc(year, month).weekday - 1;
  final days = DateTime.utc(year, month + 1, 0).day;
  final prefix =
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
  return [
    for (var i = 0; i < leading; i++) null,
    for (var day = 1; day <= days; day++)
      () {
        final date = '$prefix-${day.toString().padLeft(2, '0')}';
        return CalendarCell(
          date,
          attempts.where((a) => a.date == date).toList(),
        );
      }(),
  ];
}
