import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import 'domain_fixtures.dart';

void main() {
  test('sınav ve alana göre doğru alt dersler oluşur', () {
    expect(empty(ExamType.tyt, null).results, hasLength(9));
    expect(empty(ExamType.ayt, Track.say).results, hasLength(4));
    expect(empty(ExamType.ayt, Track.ea).results, hasLength(4));
    expect(empty(ExamType.ayt, Track.soz).results, hasLength(7));
  });

  test('soru sayısı ve katalog sürümü denemeye kopyalanır', () {
    final attempt = empty(ExamType.ayt, Track.soz);
    expect(attempt.catalogVersion, '2026.1');
    final philosophy = attempt.results.firstWhere(
      (result) => result.subjectId == 'ayt.felsefe',
    );
    expect(philosophy.questionCount, 12);
    expect(philosophy.correct, 0);
    expect(philosophy.wrong, 0);
    expect(philosophy.topicMisses, isEmpty);
  });

  test('varsayılan tür genel denemedir ve zamanlar yazılır', () {
    final attempt = empty(ExamType.tyt, null);
    expect(attempt.kind, AttemptKind.general);
    expect(attempt.date, '2026-11-24');
    expect(attempt.createdAt, fixtureNow);
    expect(attempt.updatedAt, fixtureNow);
    expect(attempt.publisher, isNull);
  });

  test('TYT denemesine alan yazılmaz', () {
    final attempt = createEmptyAttempt(
      id: 'x',
      exam: ExamType.tyt,
      track: Track.say,
      date: '2026-11-24',
      now: fixtureNow,
    );
    expect(attempt.track, isNull);
    expect(attempt.results, hasLength(9));
  });

  test('AYT denemesi alansız oluşturulamaz', () {
    expect(() => empty(ExamType.ayt, null), throwsArgumentError);
  });
}
