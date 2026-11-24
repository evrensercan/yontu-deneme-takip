import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/domain/net.dart';
import 'package:yks_deneme_takip/domain/validation.dart';

import 'domain_fixtures.dart';

Attempt branch({
  ExamType exam = ExamType.ayt,
  String subjectId = 'ayt.kimya',
  int questionCount = 20,
}) => createEmptyBranchAttempt(
  id: 'b',
  exam: exam,
  subjectId: subjectId,
  questionCount: questionCount,
  date: '2026-11-24',
  now: fixtureNow,
);

Attempt rebuilt(Attempt source, {Track? track, List<SubjectResult>? results}) =>
    Attempt(
      id: source.id,
      kind: source.kind,
      exam: source.exam,
      track: track ?? source.track,
      catalogVersion: source.catalogVersion,
      date: source.date,
      publisher: source.publisher,
      results: results ?? source.results,
      createdAt: source.createdAt,
      updatedAt: source.updatedAt,
    );

List<IssueCode> codes(Attempt attempt) =>
    validateAttempt(attempt).map((issue) => issue.code).toList();

void main() {
  test('branş denemesi tek ders ve girilen soru sayısıyla oluşur', () {
    final attempt = branch();
    expect(attempt.kind, AttemptKind.branch);
    expect(attempt.track, isNull);
    expect(attempt.results.single.subjectId, 'ayt.kimya');
    expect(attempt.results.single.questionCount, 20);
    expect(validateAttempt(attempt), isEmpty);
  });

  test('başka sınavın dersiyle branş oluşturulamaz', () {
    expect(
      () => branch(exam: ExamType.tyt, subjectId: 'ayt.kimya'),
      throwsArgumentError,
    );
  });

  test('başarı oranı net bölü soru sayısıdır', () {
    expect(successRate(20, 40), 0.5);
    expect(successRate(5, 7), closeTo(0.714, 0.001));
    expect(successRate(-1, 4), -0.25);
    expect(successRate(3, 0), 0);
  });

  test('geçersiz branş yapıları reddedilir', () {
    final base = branch();
    final line = base.results.single;
    expect(
      codes(rebuilt(base, results: [line, line])),
      contains(IssueCode.invalidBranch),
    );
    expect(
      codes(rebuilt(base, results: [line.copyWith(questionCount: 0)])),
      contains(IssueCode.invalidBranch),
    );
    expect(
      codes(
        rebuilt(
          base,
          results: [line.copyWith(questionCount: maxBranchQuestions + 1)],
        ),
      ),
      contains(IssueCode.invalidBranch),
    );
    expect(
      codes(rebuilt(base, track: Track.say)),
      contains(IssueCode.invalidBranch),
    );
    final tyt = branch(exam: ExamType.tyt, subjectId: 'tyt.kimya');
    expect(
      codes(rebuilt(tyt, results: [line])),
      contains(IssueCode.invalidBranch),
    );
  });
}
