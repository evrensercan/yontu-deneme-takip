import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/features/analysis/net_trend_chart.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Attempt branch(String id, String subject, String date, int q, int correct) {
  final a = createEmptyBranchAttempt(
    id: id,
    exam: ExamType.ayt,
    subjectId: subject,
    questionCount: q,
    date: date,
    now: dataNow,
  );
  return a.copyWith(results: [a.results.single.copyWith(correct: correct)]);
}

Attempt ayt(String id, String date, Track track, int correct) {
  final a = attemptOn(id, date, exam: ExamType.ayt, track: track);
  final subject = track == Track.soz ? 'ayt.edebiyat' : 'ayt.matematik';
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.subjectId == subject ? r.copyWith(correct: correct) : r,
    ],
  );
}

Future<AppRepository> open(WidgetTester tester, List<Attempt> attempts) async {
  final repo = memoryRepository();
  await tester.runAsync(() async {
    await repo.saveProfile(sampleProfile);
    for (final attempt in attempts) {
      await repo.saveAttempt(attempt);
    }
  });
  await pumpApp(tester, repo);
  return repo;
}

void main() {
  testWidgets('konu sınırı uyarısı aşılanın yanlış olduğunu söyler', (
    tester,
  ) async {
    final base = attemptOn('d', '2026-11-20');
    final attempt = base.copyWith(
      results: [
        for (final r in base.results)
          r.subjectId == 'tyt.turkce'
              ? r.copyWith(
                  correct: 30,
                  wrong: 4,
                  topicMisses: const [
                    TopicMiss(
                      topicId: 'tyt.turkce.sozcukte-anlam',
                      wrong: 3,
                      blank: 0,
                    ),
                  ],
                )
              : r,
      ],
    );
    final repo = await open(tester, [attempt]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    await tester.enterText(fieldIn('tyt.turkce-wrong'), '1');
    await tester.pump();
    await tapButton(tester, 'Devam');
    expect(
      find.textContaining('Türkçe: işaretli yanlışlar girilen yanlış'),
      findsOneWidget,
    );
    await disposeApp(tester, repo);
  });

  testWidgets('profil alanı değişince Analiz yeni alana geçer', (tester) async {
    final repo = await open(tester, [
      ayt('ea', '2026-11-01', Track.ea, 20),
      ayt('say', '2026-11-02', Track.say, 30),
      ayt('soz', '2026-11-03', Track.soz, 15),
    ]);
    await tester.tap(find.text('Analiz').last);
    await settle(tester);
    await tester.tap(find.text('AYT'));
    await settle(tester);
    await tester.tap(find.byTooltip('Filtrele'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sayısal').last);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await settle(tester);
    expect(
      tester
          .widget<NetTrendChart>(find.byType(NetTrendChart))
          .points
          .single
          .value,
      30,
    );
    await tester.runAsync(
      () => repo.saveProfile(sampleProfile.copyWith(track: Track.soz)),
    );
    await settle(tester);
    expect(
      tester
          .widget<NetTrendChart>(find.byType(NetTrendChart))
          .points
          .single
          .value,
      15,
    );
    await disposeApp(tester, repo);
  });

  testWidgets('seçili branş dersi kalmayınca filtre tüm branşları gösterir', (
    tester,
  ) async {
    final repo = await open(tester, [
      branch('k', 'ayt.kimya', '2026-11-15', 20, 10),
      branch('f', 'ayt.fizik', '2026-11-14', 20, 10),
    ]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('Branş'));
    await settle(tester);
    await tester.tap(find.text('Kimya').first);
    await settle(tester);
    expect(find.text('14 Kasım'), findsNothing);
    await tester.runAsync(() => repo.deleteAttempt('k'));
    await settle(tester);
    expect(find.text('14 Kasım'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('soru sayısı farklı branş detayında oran farkı görünür', (
    tester,
  ) async {
    final repo = await open(tester, [
      branch('a', 'ayt.kimya', '2026-11-10', 20, 10),
      branch('b', 'ayt.kimya', '2026-11-15', 30, 18),
    ]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('15 Kasım'));
    await settle(tester);
    expect(find.text('Başarı oranı: +10 puan'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
