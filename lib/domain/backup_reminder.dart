import 'models.dart';

const int backupReminderDays = 14;

/// Son yedekten (veya kapatılan hatırlatmadan) bu yana yeterli süre geçtiyse
/// ve o tarihten sonra veri değiştiyse true döner.
bool shouldRemindBackup({
  required List<Attempt> attempts,
  String? lastBackupAt,
  String? dismissedAt,
  required DateTime now,
}) {
  if (attempts.isEmpty) return false;
  final marks = [
    ?DateTime.tryParse(lastBackupAt ?? ''),
    ?DateTime.tryParse(dismissedAt ?? ''),
  ];
  const wait = Duration(days: backupReminderDays);
  if (marks.isEmpty) {
    final created = [for (final a in attempts) ?DateTime.tryParse(a.createdAt)];
    if (created.isEmpty) return false;
    final first = created.reduce((a, b) => a.isBefore(b) ? a : b);
    return now.difference(first) >= wait;
  }
  final reference = marks.reduce((a, b) => a.isAfter(b) ? a : b);
  if (now.difference(reference) < wait) return false;
  return attempts.any((a) {
    final changed = DateTime.tryParse(a.updatedAt);
    return changed != null && changed.isAfter(reference);
  });
}
