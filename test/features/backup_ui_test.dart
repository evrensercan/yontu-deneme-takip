import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/app.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/data/backup.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/features/profile/backup_file_service.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

class FakeBackupFiles implements BackupFileService {
  String? savedName;
  Uint8List? savedBytes;
  String? openText;
  bool saveResult = true;

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    savedName = fileName;
    savedBytes = bytes;
    return saveResult;
  }

  @override
  Future<String?> open() async => openText;
}

Attempt kimya(String id) {
  final a = createEmptyBranchAttempt(
    id: id,
    exam: ExamType.ayt,
    subjectId: 'ayt.kimya',
    questionCount: 20,
    date: '2026-10-05',
    now: dataNow,
  );
  return a.copyWith(results: [a.results.single.copyWith(correct: 12)]);
}

Future<AppRepository> openProfile(
  WidgetTester tester,
  FakeBackupFiles files,
  List<Attempt> attempts,
) async {
  final repo = memoryRepository();
  await tester.runAsync(() async {
    await repo.saveProfile(sampleProfile);
    for (final attempt in attempts) {
      await repo.saveAttempt(attempt);
    }
  });
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(YksApp(repository: repo, backupFiles: files));
  await settle(tester);
  await tester.tap(find.byTooltip('Profil'));
  await settle(tester);
  return repo;
}

String backupText(List<Attempt> attempts) => jsonEncode(
  BackupFile(
    app: backupAppId,
    backupVersion: currentBackupVersion,
    exportedAt: dataNow,
    catalogVersion: '2026.1',
    profile: sampleProfile.copyWith(name: 'Yedekli'),
    attempts: attempts,
  ).toJson(),
);

void main() {
  testWidgets('yedek dosya adı tarihli olur ve içerik geçerlidir', (
    tester,
  ) async {
    final files = FakeBackupFiles();
    final repo = await openProfile(tester, files, [kimya('k')]);
    await tapButton(tester, 'Yedek al');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await settle(tester);
    expect(
      files.savedName,
      matches(RegExp(r'^yks-yedek-\d{4}-\d{2}-\d{2}\.json$')),
    );
    final parsed = parseBackup(utf8.decode(files.savedBytes!));
    expect((parsed as BackupParseSuccess).backup.attempts.single.id, 'k');
    expect(find.text('Yedek kaydedildi'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('geçerli yedek özet gösterip onay ister, vazgeçilirse değişmez', (
    tester,
  ) async {
    final files = FakeBackupFiles()..openText = backupText([kimya('yedek')]);
    final repo = await openProfile(tester, files, [
      attemptOn('mevcut', '2026-11-20'),
    ]);
    await tapButton(tester, 'Yedekten geri yükle');
    expect(find.textContaining('1 deneme'), findsOneWidget);
    expect(find.textContaining('5 Ekim 2026'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await settle(tester);
    expect((await tester.runAsync(repo.listAttempts))!.single.id, 'mevcut');
    await disposeApp(tester, repo);
  });

  testWidgets('onaylanınca branş denemesi aynen geri gelir', (tester) async {
    final files = FakeBackupFiles()..openText = backupText([kimya('yedek')]);
    final repo = await openProfile(tester, files, [
      attemptOn('mevcut', '2026-11-20'),
    ]);
    await tapButton(tester, 'Yedekten geri yükle');
    await tester.tap(find.widgetWithText(FilledButton, 'Geri yükle'));
    await settle(tester);
    final attempts = (await tester.runAsync(repo.listAttempts))!;
    expect(attempts.single.id, 'yedek');
    expect(attempts.single.kind, AttemptKind.branch);
    expect((await tester.runAsync(repo.getProfile))!.name, 'Yedekli');
    await disposeApp(tester, repo);
  });

  testWidgets('bozuk dosyada anlaşılır hata gösterir, veri değişmez', (
    tester,
  ) async {
    final files = FakeBackupFiles()..openText = '{bozuk';
    final repo = await openProfile(tester, files, [
      attemptOn('mevcut', '2026-11-20'),
    ]);
    await tapButton(tester, 'Yedekten geri yükle');
    expect(find.textContaining('okunamadı'), findsOneWidget);
    expect((await tester.runAsync(repo.listAttempts))!.single.id, 'mevcut');
    await disposeApp(tester, repo);
  });

  testWidgets('dosya seçimi iptal edilirse hata göstermez', (tester) async {
    final files = FakeBackupFiles();
    final repo = await openProfile(tester, files, const []);
    await tapButton(tester, 'Yedekten geri yükle');
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('uygulama silinirse verinin gideceği açıkça yazar', (
    tester,
  ) async {
    final repo = await openProfile(tester, FakeBackupFiles(), const []);
    await tester.scrollUntilVisible(
      find.textContaining('Uygulama silinirse'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('Uygulama silinirse'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
