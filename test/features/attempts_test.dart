import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Attempt filled(
  Attempt attempt,
  String subjectId,
  int correct,
  int wrong, [
  List<TopicMiss> misses = const [],
]) => attempt.copyWith(
  results: [
    for (final r in attempt.results)
      r.subjectId == subjectId
          ? r.copyWith(correct: correct, wrong: wrong, topicMisses: misses)
          : r,
  ],
);

Attempt kimya(String id, String date, int q, int correct) => filled(
  createEmptyBranchAttempt(
    id: id,
    exam: ExamType.ayt,
    subjectId: 'ayt.kimya',
    questionCount: q,
    date: date,
    now: dataNow,
  ),
  'ayt.kimya',
  correct,
  0,
);

Future<AppRepository> openAttempts(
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
  await tester.tap(find.text('Denemeler').last);
  await settle(tester);
  return repo;
}

void main() {
  final tyt = filled(attemptOn('tyt', '2026-11-20'), 'tyt.turkce', 30, 4);
  final ayt = filled(
    attemptOn('ayt', '2026-11-18', exam: ExamType.ayt, track: Track.ea),
    'ayt.matematik',
    20,
    4,
  );
  final branch = kimya('kimya', '2026-11-15', 20, 10);

  testWidgets('hiç deneme yoksa ilk deneme çağrısı görünür', (tester) async {
    final repo = await openAttempts(tester, const []);
    expect(find.text('Henüz deneme yok'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('TYT filtresi AYT denemelerini gizler', (tester) async {
    final repo = await openAttempts(tester, [tyt, ayt]);
    expect(find.text('18 Kasım'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('attempt-chip-tyt')));
    await settle(tester);
    expect(find.text('18 Kasım'), findsNothing);
    expect(find.text('20 Kasım'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('Branş filtresi genel denemeleri gizler, ders seçimi daraltır', (
    tester,
  ) async {
    final other = filled(
      createEmptyBranchAttempt(
        id: 'fizik',
        exam: ExamType.ayt,
        subjectId: 'ayt.fizik',
        questionCount: 10,
        date: '2026-11-14',
        now: dataNow,
      ),
      'ayt.fizik',
      5,
      0,
    );
    final repo = await openAttempts(tester, [tyt, branch, other]);
    await tester.tap(find.byKey(const ValueKey('attempt-chip-brans')));
    await settle(tester);
    expect(find.text('20 Kasım'), findsNothing);
    expect(find.text('15 Kasım'), findsOneWidget);
    expect(find.text('14 Kasım'), findsOneWidget);
    await tester.tap(find.text('Fizik').first);
    await settle(tester);
    expect(find.text('15 Kasım'), findsNothing);
    expect(find.text('14 Kasım'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('kartlarda AYT alanı veya branş dersi görünür', (tester) async {
    final repo = await openAttempts(tester, [ayt, branch]);
    expect(find.textContaining('Eşit Ağırlık'), findsOneWidget);
    expect(find.textContaining('Kimya'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('takvimde güne dokununca o günün kartları açılır', (
    tester,
  ) async {
    final today = DateTime.now();
    final date = '${today.year}-${today.month.toString().padLeft(2, '0')}-01';
    final repo = await openAttempts(tester, [
      filled(attemptOn('t', date), 'tyt.turkce', 10, 0),
    ]);
    await tester.tap(find.byTooltip('Takvim görünümü'));
    await settle(tester);
    await tester.tap(find.byKey(ValueKey('day-$date')));
    await settle(tester);
    expect(find.textContaining('10'), findsWidgets);
    expect(find.text('Bu günde deneme yok.'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('toplam ve ders netleri ile konu sayaçları detayda görünür', (
    tester,
  ) async {
    final attempt = filled(
      attemptOn('d', '2026-11-20'),
      'tyt.turkce',
      30,
      4,
      const [
        TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 2, blank: 0),
      ],
    );
    final repo = await openAttempts(tester, [attempt]);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    expect(find.text('Deneme Detayı'), findsOneWidget);
    expect(find.text('29'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Sözcükte Anlam'), 200);
    expect(find.text('2 yanlış'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('branş detayı ders ve başarı oranını gösterir', (tester) async {
    final repo = await openAttempts(tester, [branch]);
    await tester.tap(find.text('15 Kasım'));
    await settle(tester);
    expect(find.textContaining('Kimya'), findsWidgets);
    expect(find.textContaining('%50'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('silme onay ister, vazgeçince kalır, onaylanınca silinir', (
    tester,
  ) async {
    final repo = await openAttempts(tester, [tyt]);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Sil');
    await tester.tap(find.text('Vazgeç'));
    await settle(tester);
    expect((await tester.runAsync(repo.listAttempts))!, hasLength(1));

    await tapButton(tester, 'Sil');
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await settle(tester);
    expect((await tester.runAsync(repo.listAttempts))!, isEmpty);
    expect(find.text('Henüz deneme yok'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('düzenleme aynı id ve createdAt ile kaydeder, alan korunur', (
    tester,
  ) async {
    final repo = await openAttempts(tester, [ayt]);
    await tester.tap(find.text('18 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    expect(find.text('Sayısal'), findsNothing);
    await tapButton(tester, 'Devam');
    await tester.enterText(fieldIn('ayt.matematik-correct'), '25');
    await tester.pump();
    await tapButton(tester, 'Devam');
    await tapButton(tester, 'Kaydet');

    final saved = (await tester.runAsync(repo.listAttempts))!.single;
    expect(saved.id, 'ayt');
    expect(saved.createdAt, ayt.createdAt);
    expect(saved.track, Track.ea);
    expect(saved.results.first.correct, 25);
    expect(await tester.runAsync(repo.getDraft), isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('yanlış işaretli konuların altına inerse kayıt engellenir', (
    tester,
  ) async {
    final attempt = filled(
      attemptOn('d', '2026-11-20'),
      'tyt.turkce',
      30,
      4,
      const [
        TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 3, blank: 0),
      ],
    );
    final repo = await openAttempts(tester, [attempt]);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    await tester.enterText(fieldIn('tyt.turkce-wrong'), '1');
    await tester.pump();
    await tapButton(tester, 'Devam');
    expect(find.textContaining('Türkçe: işaretli'), findsOneWidget);
    expect(filledButton(tester, 'Kaydet').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('liste ve takvim 1,3 yazı ölçeğinde taşmaz', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = await openAttempts(tester, [tyt, ayt, branch]);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Takvim görünümü'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('TYT çipi AYT ve branş denemelerini gizler', (tester) async {
    final repo = await openAttempts(tester, [tyt, ayt, branch]);
    await tester.tap(find.byKey(const ValueKey('attempt-chip-tyt')));
    await settle(tester);
    expect(find.text('20 Kasım'), findsOneWidget);
    expect(find.text('18 Kasım'), findsNothing);
    expect(find.text('15 Kasım'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('Tümü seçilince branş ders seçimi temizlenir', (tester) async {
    final repo = await openAttempts(tester, [tyt, branch]);
    await tester.tap(find.byKey(const ValueKey('attempt-chip-brans')));
    await settle(tester);
    await tester.tap(find.text('Kimya').first);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('attempt-chip-tumu')));
    await settle(tester);
    expect(find.text('20 Kasım'), findsOneWidget);
    expect(find.text('15 Kasım'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('attempt-chip-brans')));
    await settle(tester);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Kimya'),
    );
    expect(chip.selected, isFalse);
    await disposeApp(tester, repo);
  });

  testWidgets('ikon düğmesi takvime ve listeye geçer', (tester) async {
    final repo = await openAttempts(tester, [tyt]);
    await tester.tap(find.byTooltip('Takvim görünümü'));
    await settle(tester);
    expect(find.byTooltip('Liste görünümü'), findsOneWidget);
    await tester.tap(find.byTooltip('Liste görünümü'));
    await settle(tester);
    expect(find.text('20 Kasım'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
