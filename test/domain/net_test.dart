import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/domain/net.dart';

import 'domain_fixtures.dart';

void main() {
  test('net dört yanlış bir doğru kuralıyla hesaplanır', () {
    expect(calcNet(32, 8), 30);
    expect(calcNet(72, 17), 67.75);
    expect(calcNet(0, 4), -1);
    expect(calcNet(0, 0), 0);
  });

  test('boş soru sayısı hesaplanır', () {
    expect(calcBlank(40, 32, 7), 1);
    expect(calcBlank(40, 32, 8), 0);
  });

  test('özet toplam, test ve alt ders netlerini verir', () {
    final base = withResult('tyt.turkce', correct: 32, wrong: 8);
    final attempt = base.copyWith(
      results: [
        for (final result in base.results)
          switch (result.subjectId) {
            'tyt.tarih' => result.copyWith(correct: 4, wrong: 1),
            'tyt.cografya' => result.copyWith(correct: 3, wrong: 2),
            _ => result,
          },
      ],
    );

    final summary = summarizeAttempt(attempt);
    expect(summary.total.questionCount, 120);
    expect(summary.total.correct, 39);
    expect(summary.total.wrong, 11);
    expect(summary.total.blank, 70);
    expect(summary.total.net, 36.25);

    expect(summary.byTest.map((line) => line.testId), [
      'tyt-turkce',
      'tyt-sosyal',
      'tyt-matematik',
      'tyt-fen',
    ]);
    final social = summary.byTest[1];
    expect(social.name, 'Sosyal Bilimler');
    expect(social.questionCount, 20);
    expect(social.net, 6.25);

    expect(summary.bySubject, hasLength(9));
    final history = summary.bySubject.firstWhere(
      (line) => line.subjectId == 'tyt.tarih',
    );
    expect(history.name, 'Tarih');
    expect(history.net, 3.75);
    expect(history.blank, 0);
  });

  test('eski denemenin kayıtlı soru sayısı kullanılır', () {
    final attempt = withResult(
      'tyt.felsefe',
      correct: 7,
      wrong: 2,
      questionCount: 12,
    );
    final line = summarizeAttempt(
      attempt,
    ).bySubject.firstWhere((item) => item.subjectId == 'tyt.felsefe');
    expect(line.questionCount, 12);
    expect(line.blank, 3);
    expect(line.net, 6.5);
  });

  test('katalogdan çıkmış ders toplama girer ve Diğer altında görünür', () {
    final base = empty(ExamType.tyt, null);
    final attempt = base.copyWith(
      results: [
        ...base.results,
        const SubjectResult(
          subjectId: 'tyt.eski',
          questionCount: 10,
          correct: 8,
          wrong: 2,
          topicMisses: [],
        ),
      ],
    );

    final summary = summarizeAttempt(attempt);
    expect(summary.total.questionCount, 130);
    expect(summary.total.net, 7.5);
    expect(summary.byTest.last.testId, otherTestId);
    expect(summary.byTest.last.name, 'Diğer');
    expect(summary.byTest.last.net, 7.5);
  });
}
