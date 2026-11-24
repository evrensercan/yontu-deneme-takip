const List<String> _months = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

/// Tarihi saat dilimine çevirmeden yerel `YYYY-MM-DD` metnine dönüştürür.
String toLocalDateString(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime parseLocalDate(String value) {
  final parts = value.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

/// İki yerel gün arasındaki gün sayısı. Yaz saati farkı etkilemez.
int daysBetween(String from, String to) {
  DateTime utc(String value) {
    final local = parseLocalDate(value);
    return DateTime.utc(local.year, local.month, local.day);
  }

  return utc(to).difference(utc(from)).inDays;
}

String monthNameTr(int month) => _months[month - 1];

/// `2026-11-24` -> `24 Kasım`
String formatDayMonth(String date) {
  final value = parseLocalDate(date);
  return '${value.day} ${monthNameTr(value.month)}';
}

/// `2026-11-24` -> `24 Kasım 2026`
String formatFullDate(String date) =>
    '${formatDayMonth(date)} ${parseLocalDate(date).year}';
