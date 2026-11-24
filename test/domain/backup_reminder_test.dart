import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/domain/backup_reminder.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';

final DateTime now = DateTime(2026, 11, 24, 12);

String daysAgo(int days) =>
    now.subtract(Duration(days: days)).toIso8601String();

Attempt created(String id, int days) =>
    attemptOn(id, '2026-11-01', createdAt: daysAgo(days));

void main() {
  test('deneme yoksa hatırlatmaz', () {
    expect(shouldRemindBackup(attempts: const [], now: now), isFalse);
  });

  test('hiç yedek yokken ilk deneme 14 günden yeniyse hatırlatmaz', () {
    expect(shouldRemindBackup(attempts: [created('a', 13)], now: now), isFalse);
  });

  test('hiç yedek yokken ilk deneme 14 gün eskiyse hatırlatır', () {
    expect(shouldRemindBackup(attempts: [created('a', 14)], now: now), isTrue);
  });

  test('son yedekten sonra değişiklik varsa ve 14 gün geçtiyse hatırlatır', () {
    expect(
      shouldRemindBackup(
        attempts: [created('a', 30), created('b', 10)],
        lastBackupAt: daysAgo(20),
        now: now,
      ),
      isTrue,
    );
  });

  test('son yedekten sonra değişiklik yoksa hatırlatmaz', () {
    expect(
      shouldRemindBackup(
        attempts: [created('a', 30)],
        lastBackupAt: daysAgo(20),
        now: now,
      ),
      isFalse,
    );
  });

  test('kapatılan hatırlatma 14 gün boyunca susar', () {
    expect(
      shouldRemindBackup(
        attempts: [created('a', 30), created('b', 1)],
        lastBackupAt: daysAgo(40),
        dismissedAt: daysAgo(5),
        now: now,
      ),
      isFalse,
    );
  });

  test('bozuk tarih metni hatırlatmayı bozmaz', () {
    expect(
      shouldRemindBackup(
        attempts: [created('a', 30)],
        lastBackupAt: 'bozuk',
        now: now,
      ),
      isTrue,
    );
  });
}
