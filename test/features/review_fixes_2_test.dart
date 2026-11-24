import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/app.dart';
import 'package:yks_deneme_takip/data/app_database.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';
import 'backup_ui_test.dart' show FakeBackupFiles, backupText;

Future<void> insertCorrupt(AppDatabase db) => db
    .into(db.attempts)
    .insert(
      AttemptsCompanion.insert(
        id: 'bozuk',
        kind: 'general',
        exam: 'TYT',
        date: '2026-11-21',
        createdAt: dataNow,
        updatedAt: dataNow,
        payload: '{bozuk',
      ),
    );

void main() {
  test('okunamayan deneme sayısı bildirilir', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = AppRepository(db);
    addTearDown(repo.close);
    await repo.saveAttempt(attemptOn('a', '2026-11-20'));
    expect(await repo.unreadableAttemptCount(), 0);
    await insertCorrupt(db);
    expect(await repo.unreadableAttemptCount(), 1);
  });

  testWidgets('okunamayan deneme yedekte eksik kalırsa kullanıcı uyarılır', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = AppRepository(db);
    final files = FakeBackupFiles();
    await tester.runAsync(() async {
      await repo.saveProfile(sampleProfile);
      await repo.saveAttempt(attemptOn('a', '2026-11-20'));
      await insertCorrupt(db);
    });
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(YksApp(repository: repo, backupFiles: files));
    await settle(tester);
    await tester.tap(find.byTooltip('Profil'));
    await settle(tester);
    await tapButton(tester, 'Yedek al');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await settle(tester);
    expect(find.textContaining('1 deneme okunamadı'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('yedekten geri yükleme son yedek tarihini yazar', (tester) async {
    final repo = memoryRepository();
    final files = FakeBackupFiles()
      ..openText = backupText([attemptOn('y', '2026-10-01')]);
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(YksApp(repository: repo, backupFiles: files));
    await settle(tester);
    await tester.tap(find.byTooltip('Profil'));
    await settle(tester);
    await tapButton(tester, 'Yedekten geri yükle');
    await tester.tap(find.widgetWithText(FilledButton, 'Geri yükle'));
    await settle(tester);
    expect(
      await tester.runAsync(() => repo.getSetting(settingLastBackupAt)),
      isNotNull,
    );
    await disposeApp(tester, repo);
  });
}
