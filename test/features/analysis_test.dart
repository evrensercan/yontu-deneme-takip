import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/features/analysis/net_trend_chart.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Attempt tytWith(
  String id,
  String date,
  int turkce, [
  List<TopicMiss> misses = const [],
]) {
  final a = attemptOn(id, date);
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.subjectId == 'tyt.turkce'
            ? r.copyWith(
                correct: turkce,
                wrong: misses.isEmpty ? 0 : 5,
                topicMisses: misses,
              )
            : r,
    ],
  );
}

Attempt aytWith(String id, String date, Track track, int math) {
  final a = attemptOn(id, date, exam: ExamType.ayt, track: track);
  final subject = track == Track.soz ? 'ayt.edebiyat' : 'ayt.matematik';
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.subjectId == subject ? r.copyWith(correct: math) : r,
    ],
  );
}

Attempt kimya(String id, String date, int q, int correct) {
  final a = createEmptyBranchAttempt(
    id: id,
    exam: ExamType.ayt,
    subjectId: 'ayt.kimya',
    questionCount: q,
    date: date,
    now: dataNow,
  );
  return a.copyWith(results: [a.results.single.copyWith(correct: correct)]);
}

Future<AppRepository> openAnalysis(
  WidgetTester tester,
  List<Attempt> attempts,
) async {
  final repo = memoryRepository();
  await tester.runAsync(() async {
    await repo.saveProfile(sampleProfile);
    for (final attempt in attempts) {
      await repo.saveAttempt(attempt);
    }
  });
  await pumpApp(tester, repo);
  await tester.tap(find.text('Analiz').last);
  await settle(tester);
  return repo;
}

void main() {
  final three = [
    tytWith('a', '2026-11-01', 10),
    tytWith('b', '2026-11-08', 15),
    tytWith('c', '2026-11-15', 25),
  ];

  testWidgets('0 denemede ilk deneme çağrısı gösterir', (tester) async {
    final repo = await openAnalysis(tester, const []);
    expect(find.text('Analiz için deneme ekle'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('1-2 denemede grafik var ama eğilim cümlesi yok', (tester) async {
    final repo = await openAnalysis(tester, three.take(2).toList());
    expect(find.byType(NetTrendChart), findsOneWidget);
    expect(find.textContaining('yükseliyor'), findsNothing);
    expect(find.textContaining('en az 3 deneme'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('3+ denemede özet cümle ve ders kartları görünür', (
    tester,
  ) async {
    final repo = await openAnalysis(tester, three);
    expect(find.textContaining('Türkçe yükseliyor'), findsOneWidget);
    await scrollDown(tester, find.text('Ders performansı'), 200);
    expect(find.text('Ders performansı'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('grafik hedefi alır ve semantics özeti sunar', (tester) async {
    final handle = tester.ensureSemantics();
    final repo = await openAnalysis(tester, three);
    final chart = tester.widget<NetTrendChart>(find.byType(NetTrendChart));
    expect(chart.target, 90);
    expect(find.bySemanticsLabel(RegExp('Hedef 90')), findsOneWidget);
    handle.dispose();
    await disposeApp(tester, repo);
  });

  testWidgets('AYT profil alanıyla gelir, alan değişince veri değişir', (
    tester,
  ) async {
    final repo = await openAnalysis(tester, [
      aytWith('ea', '2026-11-01', Track.ea, 20),
      aytWith('say', '2026-11-02', Track.say, 30),
    ]);
    await tester.tap(find.text('AYT'));
    await settle(tester);
    expect(
      tester
          .widget<NetTrendChart>(find.byType(NetTrendChart))
          .points
          .single
          .value,
      20,
    );
    await pickFilter(tester, 'Sayısal');
    expect(
      tester
          .widget<NetTrendChart>(find.byType(NetTrendChart))
          .points
          .single
          .value,
      30,
    );
    await disposeApp(tester, repo);
  });

  testWidgets('Son 5 seçimi veri sayısını sınırlar', (tester) async {
    final many = [
      for (var i = 1; i <= 7; i++) tytWith('t$i', '2026-11-0$i', i),
    ];
    final repo = await openAnalysis(tester, many);
    expect(
      tester.widget<NetTrendChart>(find.byType(NetTrendChart)).points,
      hasLength(5),
    );
    await pickFilter(tester, 'Tümü');
    expect(
      tester.widget<NetTrendChart>(find.byType(NetTrendChart)).points,
      hasLength(7),
    );
    await disposeApp(tester, repo);
  });

  testWidgets('Ders görünümünde Kimya başarı oranıyla ve hedefsiz görünür', (
    tester,
  ) async {
    final repo = await openAnalysis(tester, [
      kimya('k1', '2026-11-01', 20, 10),
      kimya('k2', '2026-11-02', 40, 30),
    ]);
    await tester.tap(find.text('AYT'));
    await settle(tester);
    await tapChip(tester, 'ayt.kimya');
    final chart = tester.widget<NetTrendChart>(find.byType(NetTrendChart));
    expect(chart.target, isNull);
    expect(chart.points.map((p) => p.value), [50, 75]);
    await disposeApp(tester, repo);
  });

  testWidgets('Ders kaynağı Genel seçilince branş sonuçları çıkar', (
    tester,
  ) async {
    final repo = await openAnalysis(tester, [
      kimya('k1', '2026-11-01', 20, 10),
    ]);
    await tester.tap(find.text('AYT'));
    await settle(tester);
    await tapChip(tester, 'ayt.kimya');
    expect(find.byType(NetTrendChart), findsOneWidget);
    await pickFilter(tester, 'Genel');
    expect(find.byType(NetTrendChart), findsNothing);
    expect(find.text('Son 5 sonuç · Genel'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('konu işaretlenmemişse açıklama görünür', (tester) async {
    final repo = await openAnalysis(tester, three);
    await scrollDown(tester, find.textContaining('işaretledikçe en çok'), 300);
    expect(find.textContaining('işaretledikçe en çok'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('konu başarı yüzdesi göstermez', (tester) async {
    final repo = await openAnalysis(tester, [
      tytWith('a', '2026-11-01', 20, const [
        TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 2, blank: 0),
      ]),
    ]);
    await scrollDown(tester, find.text('Sözcükte Anlam'), 300);
    expect(find.text('2 fire'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('öncelikli konuda baskın sebep yazar', (tester) async {
    final repo = await openAnalysis(tester, [
      tytWith('a', '2026-11-01', 20, const [
        TopicMiss(
          topicId: 'tyt.turkce.sozcukte-anlam',
          wrong: 2,
          blank: 0,
          errorTypes: {ErrorType.attention: 2},
        ),
      ]),
      tytWith('b', '2026-11-08', 20, const [
        TopicMiss(
          topicId: 'tyt.turkce.sozcukte-anlam',
          wrong: 1,
          blank: 0,
          errorTypes: {ErrorType.attention: 1},
        ),
      ]),
    ]);
    await scrollDown(tester, find.text('Sözcükte Anlam'), 300);
    expect(
      find.text('Türkçe · 2 denemede · çoğu dikkat hatası'),
      findsOneWidget,
    );
    await disposeApp(tester, repo);
  });

  testWidgets('işlem hatası çoğunluktaysa doğru yazımla görünür', (
    tester,
  ) async {
    final repo = await openAnalysis(tester, [
      tytWith('a', '2026-11-01', 20, const [
        TopicMiss(
          topicId: 'tyt.turkce.sozcukte-anlam',
          wrong: 3,
          blank: 0,
          errorTypes: {ErrorType.calculation: 3},
        ),
      ]),
    ]);
    await scrollDown(tester, find.text('Sözcükte Anlam'), 300);
    expect(
      find.text('Türkçe · 1 denemede · çoğu işlem hatası'),
      findsOneWidget,
    );
    expect(find.textContaining('i̇şlem'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('sebepsiz konuda çoğu eki görünmez', (tester) async {
    final repo = await openAnalysis(tester, [
      tytWith('a', '2026-11-01', 20, const [
        TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 3, blank: 0),
      ]),
    ]);
    await scrollDown(tester, find.text('Sözcükte Anlam'), 300);
    expect(find.textContaining('çoğu'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('analiz 1,3 yazı ölçeğinde taşmaz', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = await openAnalysis(tester, three);
    expect(tester.takeException(), isNull);
    await tapChip(tester, 'tyt.turkce');
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('üst kısım sınav anahtarı ve çiplerden oluşur', (tester) async {
    final handle = tester.ensureSemantics();
    final repo = await openAnalysis(tester, three);
    expect(find.byKey(const ValueKey('analysis-chips')), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-genel')), findsOneWidget);
    expect(find.bySemanticsLabel('Görünüm'), findsNothing);
    expect(find.text('Son 5 deneme'), findsWidgets);
    handle.dispose();
    await disposeApp(tester, repo);
  });

  testWidgets('sınav değişince Genel çipine döner, aralık korunur', (
    tester,
  ) async {
    final repo = await openAnalysis(tester, [
      ...three,
      aytWith('ea', '2026-11-20', Track.ea, 20),
    ]);
    await tapChip(tester, 'tyt.turkce');
    await pickFilter(tester, 'Son 10');
    expect(find.text('Son 10 sonuç'), findsWidgets);
    await tester.tap(find.text('AYT'));
    await settle(tester);
    expect(find.text('Son 10 deneme · EA'), findsWidgets);
    expect(find.byType(NetTrendChart), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('fire kartı konuları yakınlığa değil fireye göre sıralar', (
    tester,
  ) async {
    final repo = await openAnalysis(tester, [
      tytWith('a', '2026-11-01', 20, const [
        TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 4, blank: 0),
      ]),
      tytWith('b', '2026-11-08', 20, const [
        TopicMiss(topicId: 'tyt.turkce.cumlede-anlam', wrong: 2, blank: 0),
      ]),
    ]);
    await scrollDown(tester, find.text('Cümlede Anlam'), 300);
    expect(
      tester.getTopLeft(find.text('Sözcükte Anlam')).dy,
      lessThan(tester.getTopLeft(find.text('Cümlede Anlam')).dy),
    );
    await disposeApp(tester, repo);
  });
}

Future<void> tapChip(WidgetTester tester, String subjectId) async {
  final chip = find.byKey(ValueKey('chip-$subjectId'));
  await tester.scrollUntilVisible(
    chip,
    100,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey('analysis-chips')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.tap(chip);
  await settle(tester);
  // scrollUntilVisible dikey listeyi de kaydırır; başlığa geri dönülür.
  await tester.drag(_vertical, const Offset(0, 800));
  await settle(tester);
}

final Finder _vertical = find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

/// Filtre alt sayfasını açıp bir seçeneğe dokunur ve sayfayı kapatır.
Future<void> pickFilter(WidgetTester tester, String option) async {
  await tester.tap(find.byTooltip('Filtrele'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
  await tester.tapAt(const Offset(20, 20));
  await settle(tester);
}

/// Sayfanın dikey listesinde kaydırır (yatay çip sırası da kaydırılabilir).
Future<void> scrollDown(WidgetTester tester, Finder finder, double delta) =>
    tester.scrollUntilVisible(
      finder,
      delta,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
