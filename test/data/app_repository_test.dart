import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_database.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/domain/validation.dart';

import 'data_fixtures.dart';

void main() {
  late AppRepository repo;

  setUp(() => repo = memoryRepository());
  tearDown(() => repo.close());

  test('profil yokken null döner, kaydedilince aynen okunur', () async {
    expect(await repo.getProfile(), isNull);
    await repo.saveProfile(sampleProfile);
    expect((await repo.getProfile())!.toJson(), sampleProfile.toJson());
  });

  test('profil güncellenince tek kayıt kalır', () async {
    await repo.saveProfile(sampleProfile);
    await repo.saveProfile(sampleProfile.copyWith(name: 'Ada'));
    expect((await repo.getProfile())!.name, 'Ada');
  });

  test(
    'denemeler tarih ve oluşturma zamanına göre yeniden eskiye gelir',
    () async {
      await repo.saveAttempt(attemptOn('eski', '2026-11-01'));
      await repo.saveAttempt(
        attemptOn('ayni-gun-1', '2026-11-20', createdAt: '2026-11-20T08:00:00'),
      );
      await repo.saveAttempt(attemptOn('yeni', '2026-11-23'));
      await repo.saveAttempt(
        attemptOn('ayni-gun-2', '2026-11-20', createdAt: '2026-11-20T09:00:00'),
      );

      expect((await repo.listAttempts()).map((a) => a.id), [
        'yeni',
        'ayni-gun-2',
        'ayni-gun-1',
        'eski',
      ]);
    },
  );

  test('deneme tüm sonuçlarıyla okunur', () async {
    final attempt = attemptOn(
      'ayt',
      '2026-11-20',
      exam: ExamType.ayt,
      track: Track.soz,
    );
    await repo.saveAttempt(attempt);
    expect((await repo.getAttempt('ayt'))!.toJson(), attempt.toJson());
    expect(await repo.getAttempt('yok'), isNull);
  });

  test('aynı id ile kayıt denemeyi günceller', () async {
    final attempt = attemptOn('d1', '2026-11-20');
    await repo.saveAttempt(attempt);
    await repo.saveAttempt(attempt.copyWith(date: '2026-11-21'));
    final attempts = await repo.listAttempts();
    expect(attempts, hasLength(1));
    expect(attempts.single.date, '2026-11-21');
  });

  test('geçersiz deneme kaydedilmez ve sorunları bildirir', () async {
    await expectLater(
      repo.saveAttempt(overLimitAttempt('bad')),
      throwsA(
        isA<AttemptValidationException>().having(
          (error) => error.issues.single.code,
          'code',
          IssueCode.overLimit,
        ),
      ),
    );
    expect(await repo.listAttempts(), isEmpty);
  });

  test('deneme silinir', () async {
    await repo.saveAttempt(attemptOn('d1', '2026-11-20'));
    await repo.deleteAttempt('d1');
    expect(await repo.listAttempts(), isEmpty);
  });

  test('canlı liste kayıt ve silmede güncellenir', () async {
    final stream = repo.watchAttempts();
    final seen = expectLater(
      stream.map((items) => items.map((a) => a.id).toList()),
      emitsInOrder([
        isEmpty,
        ['d1'],
        isEmpty,
      ]),
    );
    await pumpEventQueue();
    await repo.saveAttempt(attemptOn('d1', '2026-11-20'));
    await pumpEventQueue();
    await repo.deleteAttempt('d1');
    await seen;
  });

  test('canlı profil kaydı yansıtır', () async {
    final seen = expectLater(
      repo.watchProfile().map((profile) => profile?.name),
      emitsInOrder([isNull, 'Deniz']),
    );
    await pumpEventQueue();
    await repo.saveProfile(sampleProfile);
    await seen;
  });

  test('yarım taslak geçersiz değerle de saklanır ve temizlenir', () async {
    final draft = AttemptDraft(
      id: 'current',
      step: 2,
      editingAttemptId: null,
      attempt: overLimitAttempt('taslak'),
      updatedAt: dataNow,
    );
    expect(await repo.getDraft(), isNull);
    await repo.saveDraft(draft);
    expect((await repo.getDraft())!.toJson(), draft.toJson());
    await repo.clearDraft();
    expect(await repo.getDraft(), isNull);
  });

  test('uygulama kapanıp açılınca veriler korunur', () async {
    final directory = await Directory.systemTemp.createTemp('yks_db_test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/test.sqlite');

    final first = AppRepository(AppDatabase(NativeDatabase(file)));
    await first.saveProfile(sampleProfile);
    await first.saveAttempt(attemptOn('kalici', '2026-11-20'));
    await first.close();

    final second = AppRepository(AppDatabase(NativeDatabase(file)));
    addTearDown(second.close);
    expect((await second.getProfile())!.name, 'Deniz');
    expect((await second.listAttempts()).single.id, 'kalici');
  });
}
