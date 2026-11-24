import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/app.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';
import 'backup_ui_test.dart' show FakeBackupFiles;

Future<AppRepository> openHome(
  WidgetTester tester,
  FakeBackupFiles files,
) async {
  final repo = memoryRepository();
  final old = DateTime.now().subtract(const Duration(days: 20));
  await tester.runAsync(() async {
    await repo.saveProfile(sampleProfile);
    await repo.saveAttempt(
      attemptOn('eski', '2026-11-01', createdAt: old.toIso8601String()),
    );
  });
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(YksApp(repository: repo, backupFiles: files));
  await settle(tester);
  return repo;
}

void main() {
  testWidgets('yedeksiz eski veride ana sayfa hatırlatır, kapatılınca gider', (
    tester,
  ) async {
    final repo = await openHome(tester, FakeBackupFiles());
    expect(find.text('Henüz yedek almadın'), findsOneWidget);
    await tester.tap(find.byTooltip('Hatırlatmayı kapat'));
    await settle(tester);
    expect(find.text('Henüz yedek almadın'), findsNothing);
    expect(
      await tester.runAsync(
        () => repo.getSetting(settingBackupReminderDismissedAt),
      ),
      isNotNull,
    );
    await disposeApp(tester, repo);
  });

  testWidgets('hatırlatmadaki Yedek al dosyayı kaydeder ve kartı kapatır', (
    tester,
  ) async {
    final files = FakeBackupFiles();
    final repo = await openHome(tester, files);
    await tester.tap(find.widgetWithText(FilledButton, 'Yedek al'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await settle(tester);
    expect(files.savedBytes, isNotNull);
    expect(find.text('Henüz yedek almadın'), findsNothing);
    expect(
      await tester.runAsync(() => repo.getSetting(settingLastBackupAt)),
      isNotNull,
    );
    await disposeApp(tester, repo);
  });
}
