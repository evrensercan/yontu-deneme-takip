import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/compare.dart';
import 'package:yks_deneme_takip/domain/models.dart';

const _now = '2026-11-24T10:00:00.000';

Attempt general(
  String id,
  String date, {
  ExamType exam = ExamType.ayt,
  Track? track = Track.ea,
  int math = 0,
}) {
  final attempt = createEmptyAttempt(
    id: id,
    exam: exam,
    track: track,
    date: date,
    now: _now,
  );
  final subject = exam == ExamType.ayt ? 'ayt.matematik' : 'tyt.matematik';
  return attempt.copyWith(
    results: [
      for (final r in attempt.results)
        r.subjectId == subject ? r.copyWith(correct: math) : r,
    ],
  );
}

Attempt branch(String id, String date, String subject, int q, int correct) {
  final attempt = createEmptyBranchAttempt(
    id: id,
    exam: ExamType.ayt,
    subjectId: subject,
    questionCount: q,
    date: date,
    now: _now,
  );
  return attempt.copyWith(
    results: [attempt.results.single.copyWith(correct: correct)],
  );
}

void main() {
  test('genelde aynı alanın önceki denemesi bulunur', () {
    final current = general('new', '2026-11-20');
    final say = general('say', '2026-11-19', track: Track.say);
    final ea = general('ea', '2026-11-10');
    expect(findPrevious(current, [current, say, ea])?.id, 'ea');
  });

  test('branşta aynı dersin önceki denemesi bulunur', () {
    final current = branch('new', '2026-11-20', 'ayt.kimya', 20, 10);
    final other = branch('fizik', '2026-11-19', 'ayt.fizik', 20, 10);
    final same = branch('kimya', '2026-11-01', 'ayt.kimya', 40, 10);
    expect(findPrevious(current, [other, same])?.id, 'kimya');
  });

  test('ilk denemede fark yoktur', () {
    expect(
      compareAttempts(general('a', '2026-11-20'), null).totalDelta,
      isNull,
    );
  });

  test('genel denemede toplam ve ders farkı hesaplanır', () {
    final result = compareAttempts(
      general('b', '2026-11-20', math: 12),
      general('a', '2026-11-10', math: 10),
    );
    expect(result.totalDelta, 2);
    expect(result.bestSubject?.subjectId, 'ayt.matematik');
    expect(result.worstSubject, isNull);
  });

  test('soru sayısı farklı branşta net farkı değil oran farkı verilir', () {
    final result = compareAttempts(
      branch('b', '2026-11-20', 'ayt.kimya', 20, 15),
      branch('a', '2026-11-10', 'ayt.kimya', 40, 20),
    );
    expect(result.totalDelta, isNull);
    expect(result.rateDelta, closeTo(0.25, 0.001));
  });
}
