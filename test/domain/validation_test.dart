import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/domain/validation.dart';

import 'domain_fixtures.dart';

List<IssueCode> codes(Attempt attempt) =>
    validateAttempt(attempt).map((issue) => issue.code).toList();

const _topic = 'tyt.turkce.paragrafta-yapi';

Attempt withMiss({
  int correct = 20,
  int wrong = 5,
  int taggedWrong = 0,
  int taggedBlank = 0,
}) => withResult(
  'tyt.turkce',
  correct: correct,
  wrong: wrong,
  misses: [TopicMiss(topicId: _topic, wrong: taggedWrong, blank: taggedBlank)],
);

void main() {
  test('boş ve geçerli deneme sorunsuzdur', () {
    expect(validateAttempt(empty(ExamType.tyt, null)), isEmpty);
    expect(codes(withResult('tyt.fizik', correct: 5, wrong: 2)), isEmpty);
  });

  test('doğru ve yanlış toplamı soru sayısını aşamaz', () {
    final issues = validateAttempt(
      withResult('tyt.fizik', correct: 5, wrong: 3),
    );
    expect(issues.single.code, IssueCode.overLimit);
    expect(issues.single.subjectId, 'tyt.fizik');
  });

  test('negatif değer kabul edilmez', () {
    expect(
      codes(withResult('tyt.fizik', correct: -1, wrong: 0)),
      contains(IssueCode.negative),
    );
    expect(codes(withMiss(taggedWrong: -1)), contains(IssueCode.negative));
  });

  test('işaretli yanlış girilen yanlışı aşamaz', () {
    final issues = validateAttempt(withMiss(wrong: 2, taggedWrong: 3));
    expect(issues.single.code, IssueCode.topicWrongOver);
    expect(issues.single.subjectId, 'tyt.turkce');
  });

  test('işaretli boş kalan boşu aşamaz', () {
    expect(
      codes(withMiss(correct: 39, wrong: 0, taggedBlank: 2)),
      contains(IssueCode.topicBlankOver),
    );
  });

  test('sınıra eşit konu sayacı geçerlidir', () {
    expect(codes(withMiss(wrong: 3, taggedWrong: 3, taggedBlank: 17)), isEmpty);
    expect(
      codes(withMiss(correct: 30, wrong: 3, taggedWrong: 3, taggedBlank: 7)),
      isEmpty,
    );
  });

  test('konular toplamda değerlendirilir', () {
    final attempt = withResult(
      'tyt.turkce',
      correct: 30,
      wrong: 3,
      misses: const [
        TopicMiss(topicId: _topic, wrong: 2, blank: 0),
        TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 2, blank: 0),
      ],
    );
    expect(codes(attempt), [IssueCode.topicWrongOver]);
  });

  test('düzenlemede yanlış düşürülünce kayıt sorunu ders adıyla döner', () {
    final saved = withMiss(wrong: 5, taggedWrong: 4);
    expect(validateAttempt(saved), isEmpty);

    final edited = saved.copyWith(
      results: [
        for (final result in saved.results)
          result.subjectId == 'tyt.turkce' ? result.copyWith(wrong: 2) : result,
      ],
    );
    final issues = validateAttempt(edited);
    expect(issues.single.code, IssueCode.topicWrongOver);
    expect(issues.single.subjectId, 'tyt.turkce');
  });

  test('konu sebebi konunun yanlış+boşunu aşarsa hata verir', () {
    final attempt = withResult(
      'tyt.turkce',
      correct: 20,
      wrong: 2,
      misses: const [
        TopicMiss(
          topicId: _topic,
          wrong: 1,
          blank: 0,
          errorTypes: {ErrorType.attention: 2},
        ),
      ],
    );
    final issues = validateAttempt(attempt);
    expect(issues.single.code, IssueCode.errorTypesOver);
    expect(issues.single.subjectId, 'tyt.turkce');
    expect(issues.single.topicId, _topic);
  });

  test('konu sebebi sınıra eşitse geçerlidir', () {
    final attempt = withResult(
      'tyt.turkce',
      correct: 20,
      wrong: 2,
      misses: const [
        TopicMiss(
          topicId: _topic,
          wrong: 1,
          blank: 1,
          errorTypes: {ErrorType.attention: 2},
        ),
      ],
    );
    expect(validateAttempt(attempt), isEmpty);
  });

  test('negatif konu sebebi negative verir', () {
    final attempt = withResult(
      'tyt.turkce',
      correct: 20,
      wrong: 2,
      misses: const [
        TopicMiss(
          topicId: _topic,
          wrong: 1,
          blank: 0,
          errorTypes: {ErrorType.attention: -1},
        ),
      ],
    );
    final issues = validateAttempt(attempt);
    expect(issues.map((i) => i.code), contains(IssueCode.negative));
    expect(
      issues.firstWhere((i) => i.code == IssueCode.negative).topicId,
      _topic,
    );
  });

  test('eski ders bazlı sebepli kayıt geçerli kalır', () {
    final base = withResult('tyt.fizik', correct: 5, wrong: 2);
    final attempt = base.copyWith(
      results: [
        for (final r in base.results)
          r.subjectId == 'tyt.fizik'
              ? r.copyWith(errorTypes: const {ErrorType.attention: 2})
              : r,
      ],
    );
    expect(validateAttempt(attempt), isEmpty);
  });
}
