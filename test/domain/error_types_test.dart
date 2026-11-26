import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/domain/error_types.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/domain/validation.dart';

import '../data/data_fixtures.dart';

Attempt tagged(
  String id, {
  int correct = 20,
  int wrong = 6,
  Map<ErrorType, int> types = const {},
  String subject = 'tyt.matematik',
}) {
  final a = attemptOn(id, '2026-11-20');
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.subjectId == subject
            ? r.copyWith(correct: correct, wrong: wrong, errorTypes: types)
            : r,
    ],
  );
}

SubjectResult math(Attempt a) =>
    a.results.firstWhere((r) => r.subjectId == 'tyt.matematik');

void main() {
  test('hata türleri JSON gidiş-dönüşünde korunur, sıfırlar yazılmaz', () {
    final a = tagged(
      'a',
      types: const {
        ErrorType.knowledge: 3,
        ErrorType.calculation: 2,
        ErrorType.time: 0,
      },
    );
    final json = math(a).toJson();
    expect(json['errorTypes'], {'knowledge': 3, 'calculation': 2});
    expect(Attempt.fromJson(a.toJson()).toJson(), a.toJson());
  });

  test('hata türü olmayan eski kayıt boş haritayla açılır', () {
    final json = math(tagged('a')).toJson();
    expect(json.containsKey('errorTypes'), isFalse);
    expect(SubjectResult.fromJson(json).errorTypes, isEmpty);
  });

  test('bilinmeyen hata türü FormatException verir', () {
    final json = math(tagged('a')).toJson()..['errorTypes'] = {'tahmin': 1};
    expect(() => SubjectResult.fromJson(json), throwsFormatException);
  });

  test('hata türü toplamı yanlış artı boşu aşamaz', () {
    // 40 soru, 20 doğru, 6 yanlış → 14 boş, sınır 20.
    final ok = tagged('a', types: const {ErrorType.knowledge: 20});
    final over = tagged('b', types: const {ErrorType.knowledge: 21});
    final negative = tagged('c', types: const {ErrorType.attention: -1});
    expect(validateAttempt(ok), isEmpty);
    expect(
      validateAttempt(over).map((i) => i.code),
      contains(IssueCode.errorTypesOver),
    );
    expect(
      validateAttempt(negative).map((i) => i.code),
      contains(IssueCode.negative),
    );
  });

  test('paylar toplanır ve büyükten küçüğe dizilir', () {
    final shares = buildErrorTypeShares([
      tagged('a', types: const {ErrorType.calculation: 3, ErrorType.time: 1}),
      tagged(
        'b',
        types: const {ErrorType.calculation: 1, ErrorType.knowledge: 3},
      ),
    ]);
    expect(shares.map((s) => s.type), [
      ErrorType.calculation,
      ErrorType.knowledge,
      ErrorType.time,
    ]);
    expect(shares.first.count, 4);
    expect(shares.first.share, 0.5);
    expect(shares.fold<double>(0, (sum, s) => sum + s.share), 1);
  });

  test('ders filtresi yalnız o dersi sayar', () {
    final shares = buildErrorTypeShares([
      tagged('a', types: const {ErrorType.calculation: 3}),
      tagged('b', subject: 'tyt.turkce', types: const {ErrorType.attention: 2}),
    ], subjectId: 'tyt.turkce');
    expect(shares.single.type, ErrorType.attention);
  });

  test('her türün adı ve tavsiyesi var', () {
    expect(errorTypeName(ErrorType.knowledge), 'Bilgi eksiği');
    expect(errorTypeName(ErrorType.attention), 'Dikkat hatası');
    expect(errorTypeName(ErrorType.calculation), 'İşlem hatası');
    expect(errorTypeName(ErrorType.time), 'Süre yetmedi');
    expect(errorTypeAdvice(ErrorType.calculation), contains('soru pratiği'));
  });

  test('sebep payları konu ve eski ders sebeplerini birlikte sayar', () {
    final a = tagged(
      'a',
      types: const {ErrorType.attention: 1, ErrorType.calculation: 1},
    );
    final b = tagged('b');
    final withTopic = b.copyWith(
      results: [
        for (final r in b.results)
          r.subjectId == 'tyt.matematik'
              ? r.copyWith(
                  topicMisses: const [
                    TopicMiss(
                      topicId: 'tyt.matematik.temel-kavramlar',
                      wrong: 3,
                      blank: 0,
                      errorTypes: {ErrorType.attention: 2},
                    ),
                  ],
                )
              : r,
      ],
    );
    final shares = buildErrorTypeShares([a, withTopic]);
    expect(shares.first.type, ErrorType.attention);
    expect(shares.first.count, 3);
    expect(shares, hasLength(2));
  });
}
