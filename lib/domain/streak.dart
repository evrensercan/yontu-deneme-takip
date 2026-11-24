/// Pazartesi başlayan haftaları, UTC gün aritmetiğiyle sayar.
int weeklyStreak(List<String> dates, String today) {
  final weeks = dates.map(_weekIndex).toSet();
  var week = _weekIndex(today);
  if (!weeks.contains(week)) week--;
  var streak = 0;
  while (weeks.contains(week)) {
    streak++;
    week--;
  }
  return streak;
}

int _weekIndex(String date) {
  final parts = date.split('-').map(int.parse).toList();
  final value = DateTime.utc(parts[0], parts[1], parts[2]);
  final monday = value.subtract(Duration(days: value.weekday - 1));
  return monday.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay ~/ 7;
}
