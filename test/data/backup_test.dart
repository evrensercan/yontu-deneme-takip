import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/data/backup.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import 'data_fixtures.dart';

BackupFile validBackup({List<Attempt>? attempts}) => BackupFile(
  app: backupAppId,
  backupVersion: currentBackupVersion,
  exportedAt: dataNow,
  catalogVersion: '2026.1',
  profile: sampleProfile,
  attempts:
      attempts ??
      [attemptOn('b2', '2026-11-20'), attemptOn('b1', '2026-10-05')],
);

String encoded(BackupFile backup, [Map<String, Object?> changes = const {}]) =>
    jsonEncode({...backup.toJson(), ...changes});

BackupFailure? failure(BackupParseResult result) =>
    result is BackupParseFailure ? result.reason : null;

void main() {
  late AppRepository repo;

  setUp(() => repo = memoryRepository());
  tearDown(() => repo.close());

  test('bozuk JSON reddedilir', () {
    expect(failure(parseBackup('{bozuk')), BackupFailure.invalidJson);
    expect(failure(parseBackup('')), BackupFailure.invalidJson);
  });

  test('nesne olmayan JSON geçersiz veridir', () {
    expect(failure(parseBackup('[1, 2]')), BackupFailure.invalidData);
  });

  test('başka uygulamanın dosyası reddedilir', () {
    expect(
      failure(parseBackup(encoded(validBackup(), {'app': 'baska'}))),
      BackupFailure.wrongApp,
    );
  });

  test('daha yeni sürüm yedek reddedilir', () {
    expect(
      failure(parseBackup(encoded(validBackup(), {'backupVersion': 2}))),
      BackupFailure.newerVersion,
    );
  });

  test('sınırı aşan deneme içeren yedek reddedilir', () {
    final text = encoded(validBackup(attempts: [overLimitAttempt('bad')]));
    expect(failure(parseBackup(text)), BackupFailure.invalidData);
  });

  test('eksik alan, tekrar eden id ve alansız AYT reddedilir', () {
    final missing = validBackup().toJson()..remove('profile');
    expect(
      failure(parseBackup(jsonEncode(missing))),
      BackupFailure.invalidData,
    );

    final duplicate = encoded(
      validBackup(
        attempts: [
          attemptOn('ayni', '2026-11-20'),
          attemptOn('ayni', '2026-11-21'),
        ],
      ),
    );
    expect(failure(parseBackup(duplicate)), BackupFailure.invalidData);

    final ayt = attemptOn(
      'ayt',
      '2026-11-20',
      exam: ExamType.ayt,
      track: Track.say,
    ).toJson()..['track'] = null;
    final noTrack = encoded(validBackup(attempts: const []), {
      'attempts': [ayt],
    });
    expect(failure(parseBackup(noTrack)), BackupFailure.invalidData);
  });

  test('AYT branşı kabul edilir, alanı dolu branş reddedilir', () {
    final branch = createEmptyBranchAttempt(
      id: 'branş',
      exam: ExamType.ayt,
      subjectId: 'ayt.kimya',
      questionCount: 20,
      date: '2026-11-20',
      now: dataNow,
    );
    expect(
      parseBackup(encoded(validBackup(attempts: [branch]))),
      isA<BackupParseSuccess>(),
    );
    final withTrack = branch.toJson()..['track'] = 'SAY';
    final text = encoded(validBackup(attempts: const []), {
      'attempts': [withTrack],
    });
    expect(failure(parseBackup(text)), BackupFailure.invalidData);
  });

  test('geçerli yedek önizleme bilgisi verir', () {
    final result = parseBackup(encoded(validBackup()));
    expect(result, isA<BackupParseSuccess>());
    final preview = (result as BackupParseSuccess).preview;
    expect(preview.attemptCount, 2);
    expect(preview.firstDate, '2026-10-05');
    expect(preview.lastDate, '2026-11-20');
  });

  test('denemesiz yedekte tarih aralığı boştur', () {
    final result = parseBackup(encoded(validBackup(attempts: const [])));
    final preview = (result as BackupParseSuccess).preview;
    expect(preview.attemptCount, 0);
    expect(preview.firstDate, isNull);
    expect(preview.lastDate, isNull);
  });

  test('profil yokken yedek oluşturulamaz', () async {
    await expectLater(createBackup(repo, dataNow), throwsStateError);
  });

  test(
    'yedek alınıp geri yüklenince veriler aynen döner, taslak silinir',
    () async {
      await repo.saveProfile(sampleProfile);
      final attempts = [
        attemptOn('b2', '2026-11-20'),
        attemptOn('b1', '2026-10-05'),
      ];
      for (final attempt in attempts) {
        await repo.saveAttempt(attempt);
      }
      final backup = await createBackup(repo, dataNow);
      final text = jsonEncode(backup.toJson());

      await repo.saveProfile(sampleProfile.copyWith(name: 'Değişti'));
      await repo.deleteAttempt('b1');
      await repo.saveAttempt(attemptOn('sonradan', '2026-11-22'));
      await repo.saveDraft(
        AttemptDraft(
          id: 'current',
          step: 1,
          editingAttemptId: null,
          attempt: attemptOn('taslak', '2026-11-24'),
          updatedAt: dataNow,
        ),
      );

      final parsed = parseBackup(text) as BackupParseSuccess;
      await restoreBackup(repo, parsed.backup);

      expect((await repo.getProfile())!.toJson(), sampleProfile.toJson());
      expect(
        (await repo.listAttempts()).map((a) => a.toJson()).toList(),
        attempts.map((a) => a.toJson()).toList(),
      );
      expect(await repo.getDraft(), isNull);
    },
  );

  test('geri yükleme ortada hata alırsa önceki veri aynen kalır', () async {
    await repo.saveProfile(sampleProfile);
    await repo.saveAttempt(attemptOn('mevcut', '2026-11-20'));
    final draft = AttemptDraft(
      id: 'current',
      step: 1,
      editingAttemptId: null,
      attempt: attemptOn('taslak', '2026-11-24'),
      updatedAt: dataNow,
    );
    await repo.saveDraft(draft);

    final broken = BackupFile(
      app: backupAppId,
      backupVersion: currentBackupVersion,
      exportedAt: dataNow,
      catalogVersion: '2026.1',
      profile: sampleProfile.copyWith(name: 'Yeni'),
      attempts: [
        attemptOn('ayni', '2026-11-01'),
        attemptOn('ayni', '2026-11-02'),
      ],
    );

    await expectLater(restoreBackup(repo, broken), throwsA(anything));

    expect((await repo.getProfile())!.name, 'Deniz');
    expect((await repo.listAttempts()).single.id, 'mevcut');
    expect((await repo.getDraft())!.attempt.id, 'taslak');
  });
}
