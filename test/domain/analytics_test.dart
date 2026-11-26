import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/analytics.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';

const _now = '2026-11-24T10:00:00.000';

Attempt tyt(
  String id,
  String date, {
  Map<String, int> correct = const {},
  Map<String, List<TopicMiss>> misses = const {},
  Map<String, int> wrong = const {},
}) {
  final a = createEmptyAttempt(
    id: id,
    exam: ExamType.tyt,
    date: date,
    now: _now,
  );
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.copyWith(
          correct: correct[r.subjectId] ?? 0,
          wrong: wrong[r.subjectId] ?? 0,
          topicMisses: misses[r.subjectId] ?? const [],
        ),
    ],
  );
}

Attempt ayt(String id, String date, Track track, {int kimya = 0}) {
  final a = createEmptyAttempt(
    id: id,
    exam: ExamType.ayt,
    track: track,
    date: date,
    now: _now,
  );
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.subjectId == 'ayt.kimya' ? r.copyWith(correct: kimya) : r,
    ],
  );
}

Attempt kimyaBranch(String id, String date, int q, int correct) {
  final a = createEmptyBranchAttempt(
    id: id,
    exam: ExamType.ayt,
    subjectId: 'ayt.kimya',
    questionCount: q,
    date: date,
    now: _now,
  );
  return a.copyWith(results: [a.results.single.copyWith(correct: correct)]);
}

String day(int i) => '2026-11-${i.toString().padLeft(2, '0')}';

List<Attempt> netsOf(List<int> values) => [
  for (var i = 0; i < values.length; i++)
    tyt('t$i', day(i + 1), correct: {'tyt.turkce': values[i]}),
];

void main() {
  test('AYT seçimi yalnızca aynı alanı getirir, eskiden yeniye sıralar', () {
    final result = selectAttempts(
      attempts: [
        ayt('b', day(2), Track.ea),
        ayt('s', day(3), Track.say),
        ayt('a', day(1), Track.ea),
      ],
      exam: ExamType.ayt,
      track: Track.ea,
      window: AnalysisWindow.all,
    );
    expect(result.map((a) => a.id), ['a', 'b']);
  });

  test('branş denemesi genel seçime girmez', () {
    final result = selectAttempts(
      attempts: [ayt('a', day(1), Track.say), kimyaBranch('b', day(2), 20, 10)],
      exam: ExamType.ayt,
      track: Track.say,
      window: AnalysisWindow.all,
    );
    expect(result.map((a) => a.id), ['a']);
  });

  test('pencere en yeni denemeleri alır', () {
    final result = selectAttempts(
      attempts: netsOf(List.filled(12, 5)),
      exam: ExamType.tyt,
      window: AnalysisWindow.last10,
    );
    expect(result, hasLength(10));
    expect(result.last.id, 't11');
  });

  test('net eğilimi toplam neti verir', () {
    expect(buildNetTrend(netsOf([10, 12])).map((p) => p.net), [10, 12]);
  });

  test('değişim için en az 3 deneme gerekir', () {
    expect(buildSubjectStats(netsOf([10, 12])).first.change, isNull);
    expect(buildSubjectStats(netsOf([10, 12, 16])).first.change, 4);
  });

  test('yeni hatalar daha yüksek önceliktedir', () {
    const a = 'tyt.turkce.sozcukte-anlam';
    const b = 'tyt.turkce.cumlede-anlam';
    final ranked = rankTopicPriorities([
      tyt(
        'old',
        day(1),
        wrong: {'tyt.turkce': 3},
        misses: {
          'tyt.turkce': const [TopicMiss(topicId: b, wrong: 3, blank: 0)],
        },
      ),
      tyt(
        'new',
        day(2),
        wrong: {'tyt.turkce': 3},
        misses: {
          'tyt.turkce': const [TopicMiss(topicId: a, wrong: 3, blank: 0)],
        },
      ),
    ]);
    expect(ranked[0].topicId, a);
    expect(ranked[0].score, closeTo(3, 0.001));
    expect(ranked[1].score, closeTo(2.4, 0.001));
  });

  test('özet cümlesi az veride kurulmaz, yükselen ve düşeni söyler', () {
    final attempts = [
      tyt('a', day(1), correct: {'tyt.matematik': 10, 'tyt.fizik': 6}),
      tyt('b', day(2), correct: {'tyt.matematik': 14, 'tyt.fizik': 4}),
      tyt('c', day(3), correct: {'tyt.matematik': 18, 'tyt.fizik': 3}),
      tyt('d', day(4), correct: {'tyt.matematik': 20, 'tyt.fizik': 2}),
      tyt('e', day(5), correct: {'tyt.matematik': 22, 'tyt.fizik': 2}),
    ];
    final stats = buildSubjectStats(attempts);
    expect(buildInsight(stats, 2), isNull);
    expect(
      buildInsight(stats, 5),
      'Son 5 denemede Matematik yükseliyor, Fizik düşüyor.',
    );
  });

  test('ders analizi genel ve branş sonuçlarını birlikte alır', () {
    final attempts = [
      ayt('say', day(1), Track.say, kimya: 7),
      kimyaBranch('b', day(2), 20, 15),
      ayt('ea', day(3), Track.ea),
    ];
    final entries = selectSubjectEntries(
      attempts: attempts,
      subjectId: 'ayt.kimya',
      source: SubjectSource.all,
      window: AnalysisWindow.all,
    );
    expect(entries.map((e) => e.attemptId), ['say', 'b']);
    expect(entries[0].rate, closeTo(7 / 13, 0.001));
    expect(entries[1].rate, 0.75);
  });

  test('kaynak filtresi uygulanır', () {
    final attempts = [
      ayt('say', day(1), Track.say, kimya: 7),
      kimyaBranch('b', day(2), 20, 15),
    ];
    List<String> ids(SubjectSource source) => selectSubjectEntries(
      attempts: attempts,
      subjectId: 'ayt.kimya',
      source: source,
      window: AnalysisWindow.all,
    ).map((e) => e.attemptId).toList();
    expect(ids(SubjectSource.general), ['say']);
    expect(ids(SubjectSource.branch), ['b']);
  });

  test('ders özeti soru sayısı farkını başarı oranıyla karşılaştırır', () {
    final entries = selectSubjectEntries(
      attempts: [
        kimyaBranch('a', day(1), 40, 20),
        kimyaBranch('b', day(2), 10, 7),
        kimyaBranch('c', day(3), 20, 18),
      ],
      subjectId: 'ayt.kimya',
      source: SubjectSource.branch,
      window: AnalysisWindow.all,
    );
    final analysis = buildSubjectAnalysis(entries);
    expect(analysis.avgRate, closeTo((0.5 + 0.7 + 0.9) / 3, 0.001));
    expect(analysis.rateChange, closeTo(0.3, 0.001));
    expect(buildSubjectAnalysis(entries.take(2).toList()).rateChange, isNull);
  });

  test('ders konu önceliği yalnızca o dersi sayar', () {
    const kimya = 'ayt.kimya.gazlar';
    final branch = kimyaBranch('b', day(1), 20, 10);
    final attempt = branch.copyWith(
      results: [
        branch.results.single.copyWith(
          wrong: 2,
          topicMisses: const [TopicMiss(topicId: kimya, wrong: 2, blank: 0)],
        ),
      ],
    );
    final other = tyt(
      't',
      day(2),
      wrong: {'tyt.turkce': 3},
      misses: {
        'tyt.turkce': const [
          TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 3, blank: 0),
        ],
      },
    );
    final ranked = rankSubjectTopics([attempt, other], 'ayt.kimya');
    expect(ranked.single.topicId, kimya);
  });

  group('baskın sebep', () {
    const topic = 'tyt.turkce.sozcukte-anlam';
    Attempt uslu(String id, int day, [Map<ErrorType, int> types = const {}]) =>
        tyt(
          id,
          '2026-11-0$day',
          wrong: {'tyt.turkce': 3},
          misses: {
            'tyt.turkce': [
              TopicMiss(topicId: topic, wrong: 3, blank: 0, errorTypes: types),
            ],
          },
        );

    test('öncelikli konu baskın sebebi verir', () {
      final top = rankTopicPriorities([
        uslu('a', 1, {ErrorType.attention: 2, ErrorType.time: 1}),
        uslu('b', 2, {ErrorType.attention: 2}),
      ]).first;
      expect(top.errorTypes, {ErrorType.attention: 4, ErrorType.time: 1});
      expect(top.dominantErrorType, ErrorType.attention);
    });

    test('eşitlikte baskın sebep yoktur', () {
      final top = rankTopicPriorities([
        uslu('a', 1, {ErrorType.time: 1, ErrorType.calculation: 1}),
      ]).first;
      expect(top.dominantErrorType, isNull);
    });

    test('12 hatadan yalnızca 1i etiketliyse baskın sebep yoktur', () {
      final top = rankTopicPriorities([
        for (var i = 1; i <= 4; i++)
          uslu('a$i', i, i == 1 ? {ErrorType.attention: 1} : const {}),
      ]).first;
      expect(top.total, 12);
      expect(top.dominantErrorType, isNull);
    });

    test('kesin çoğunluktaki sebep baskındır', () {
      final top = rankTopicPriorities([
        uslu('a', 1, {ErrorType.time: 2, ErrorType.calculation: 1}),
      ]).first;
      expect(top.dominantErrorType, ErrorType.time);
    });

    test('sebepsiz konunun baskın sebebi yoktur', () {
      expect(
        rankTopicPriorities([uslu('a', 1)]).first.dominantErrorType,
        isNull,
      );
    });
  });

  group('rankTopicsByFire', () {
    const a = 'tyt.turkce.sozcukte-anlam';
    const b = 'tyt.turkce.cumlede-anlam';
    Attempt turkce(String id, int d, List<TopicMiss> misses) => tyt(
      id,
      day(d),
      wrong: {'tyt.turkce': misses.fold(0, (s, m) => s + m.wrong)},
      misses: {'tyt.turkce': misses},
    );

    test('toplam fireye göre sıralar, yakınlığa bakmaz', () {
      final ranked = rankTopicsByFire([
        turkce('old', 1, const [TopicMiss(topicId: a, wrong: 6, blank: 0)]),
        turkce('new', 2, const [TopicMiss(topicId: b, wrong: 4, blank: 0)]),
      ]);
      expect(ranked.map((t) => t.topicId).toList(), [a, b]);
    });

    test('eşit firede daha çok denemede görülen önce gelir', () {
      final ranked = rankTopicsByFire([
        turkce('x', 1, const [
          TopicMiss(topicId: a, wrong: 2, blank: 0),
          TopicMiss(topicId: b, wrong: 4, blank: 0),
        ]),
        turkce('y', 2, const [TopicMiss(topicId: a, wrong: 2, blank: 0)]),
      ]);
      expect(ranked.map((t) => t.topicId).toList(), [a, b]);
    });

    test('subjectId verilince yalnız o dersin konuları gelir', () {
      final attempt = tyt(
        'm',
        day(1),
        wrong: {'tyt.turkce': 2, 'tyt.matematik': 3},
        misses: {
          'tyt.turkce': const [TopicMiss(topicId: a, wrong: 2, blank: 0)],
          'tyt.matematik': [
            TopicMiss(
              topicId: getSubject(
                'tyt.matematik',
              )!.topicGroups.first.topics.first.id,
              wrong: 3,
              blank: 0,
            ),
          ],
        },
      );
      final ranked = rankTopicsByFire([attempt], subjectId: 'tyt.turkce');
      expect(ranked.map((t) => t.topicId).toList(), [a]);
    });

    test('limit uygulanır', () {
      final topics = getSubject('tyt.turkce')!.topicGroups
          .expand((g) => g.topics)
          .take(6)
          .map((t) => TopicMiss(topicId: t.id, wrong: 1, blank: 0))
          .toList();
      expect(rankTopicsByFire([turkce('l', 1, topics)]).length, 5);
    });
  });
}
