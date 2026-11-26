import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import 'domain_fixtures.dart';

void main() {
  final attempt = withResult(
    'tyt.turkce',
    correct: 32,
    wrong: 6,
    misses: const [
      TopicMiss(topicId: 'tyt.turkce.cumlede-anlam', wrong: 2, blank: 1),
    ],
  ).copyWith(publisher: 'Örnek Yayın');

  const profile = Profile(
    id: 'me',
    name: 'Deniz',
    track: Track.ea,
    targets: {ExamType.tyt: 90, ExamType.ayt: 60.5},
    createdAt: fixtureNow,
    updatedAt: fixtureNow,
  );

  test('deneme JSON dönüşümünde aynen korunur', () {
    expect(Attempt.fromJson(attempt.toJson()).toJson(), attempt.toJson());
  });

  test('JSON değerleri tasarımdaki metinleri kullanır', () {
    final json = empty(ExamType.ayt, Track.soz).toJson();
    expect(json['exam'], 'AYT');
    expect(json['track'], 'SOZ');
    expect(json['kind'], 'general');
  });

  test('TYT denemesinde alan null kalır', () {
    expect(attempt.toJson()['track'], isNull);
    expect(Attempt.fromJson(attempt.toJson()).track, isNull);
  });

  test('profil iki ayrı hedefi korur', () {
    final restored = Profile.fromJson(profile.toJson());
    expect(restored.targets[ExamType.tyt], 90);
    expect(restored.targets[ExamType.ayt], 60.5);
    expect(profile.toJson()['targets'], {'TYT': 90.0, 'AYT': 60.5});
  });

  test('taslak ve yedek JSON dönüşümünde korunur', () {
    final draft = AttemptDraft(
      id: 'current',
      step: 2,
      editingAttemptId: 'deneme-1',
      attempt: attempt,
      updatedAt: fixtureNow,
    );
    expect(AttemptDraft.fromJson(draft.toJson()).toJson(), draft.toJson());

    final backup = BackupFile(
      app: backupAppId,
      backupVersion: currentBackupVersion,
      exportedAt: fixtureNow,
      catalogVersion: '2026.1',
      profile: profile,
      attempts: [attempt],
    );
    expect(BackupFile.fromJson(backup.toJson()).toJson(), backup.toJson());
  });

  test('copyWith null verilebilen alanları temizler', () {
    expect(attempt.copyWith(publisher: null).publisher, isNull);
    expect(attempt.copyWith(date: '2026-11-25').publisher, 'Örnek Yayın');
  });

  test('bozuk deneme verisi FormatException verir', () {
    Map<String, dynamic> changed(String key, Object? value) =>
        attempt.toJson()..[key] = value;

    expect(
      () => Attempt.fromJson(changed('exam', 'YDT')),
      throwsFormatException,
    );
    expect(
      () => Attempt.fromJson(changed('results', 'liste değil')),
      throwsFormatException,
    );
    expect(
      () => Attempt.fromJson(changed('date', '2026-13-40')),
      throwsFormatException,
    );
    expect(
      () => Attempt.fromJson(attempt.toJson()..remove('id')),
      throwsFormatException,
    );
  });

  test('ondalıklı soru sayısı kabul edilmez', () {
    final json = attempt.toJson();
    final results = (json['results'] as List).cast<Map<String, dynamic>>();
    results.first['correct'] = 3.5;
    expect(() => Attempt.fromJson(json), throwsFormatException);
  });

  test('taslak adımı 1-3 dışında olamaz', () {
    final json = AttemptDraft(
      id: 'current',
      step: 1,
      editingAttemptId: null,
      attempt: attempt,
      updatedAt: fixtureNow,
    ).toJson()..['step'] = 4;
    expect(() => AttemptDraft.fromJson(json), throwsFormatException);
  });

  test('konu sebepleri JSON gidiş dönüşünde korunur', () {
    const miss = TopicMiss(
      topicId: 'tyt.mat.uslu',
      wrong: 2,
      blank: 1,
      errorTypes: {ErrorType.attention: 2, ErrorType.time: 1},
    );
    final back = TopicMiss.fromJson(miss.toJson());
    expect(back.errorTypes, {ErrorType.attention: 2, ErrorType.time: 1});
    expect(back.errorTypeTotal, 3);
  });

  test('JSONdaki sıfır sayaçlar okunurken atılır', () {
    final miss = TopicMiss.fromJson({
      'topicId': 't',
      'wrong': 1,
      'blank': 0,
      'errorTypes': {'attention': 0},
    });
    expect(miss.errorTypes, isEmpty);
  });

  test('sebepsiz konu JSONa errorTypes yazmaz ve eski JSON okunur', () {
    const miss = TopicMiss(topicId: 't', wrong: 1, blank: 0);
    expect(miss.toJson().containsKey('errorTypes'), isFalse);
    expect(
      TopicMiss.fromJson({'topicId': 't', 'wrong': 1, 'blank': 0}).errorTypes,
      isEmpty,
    );
  });

  test('trimErrorTypes önce süre, en son bilgi düşer', () {
    expect(
      trimErrorTypes({
        ErrorType.knowledge: 1,
        ErrorType.attention: 1,
        ErrorType.calculation: 1,
        ErrorType.time: 1,
      }, 2),
      {ErrorType.knowledge: 1, ErrorType.attention: 1},
    );
    expect(trimErrorTypes({ErrorType.attention: 3}, 5), {
      ErrorType.attention: 3,
    });
  });

  test('copyWith yanlış azalınca sebepleri kırpar', () {
    const miss = TopicMiss(
      topicId: 't',
      wrong: 2,
      blank: 0,
      errorTypes: {ErrorType.attention: 1, ErrorType.time: 1},
    );
    expect(miss.copyWith(wrong: 1).errorTypes, {ErrorType.attention: 1});
  });
}
