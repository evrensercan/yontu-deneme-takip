import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/app.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:provider/provider.dart';
import 'package:yks_deneme_takip/features/hints/hint_anchor.dart';
import 'package:yks_deneme_takip/features/hints/hints_controller.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';
import 'error_type_ui_test.dart' show markTopicTwice, toTopics;

String msg(HintId id) => hintMessages[id]!;

Future<AppRepository> openWithHints(
  WidgetTester tester, {
  AppRepository? repository,
}) async {
  final repo = repository ?? memoryRepository();
  if (repository == null) {
    await tester.runAsync(() async {
      await repo.saveProfile(sampleProfile);
      // Filtreler yalnızca deneme varken görünür.
      await repo.saveAttempt(attemptOn('a1', '2026-11-20'));
    });
  }
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(YksApp(repository: repo, hintsEnabled: true));
  await settle(tester);
  return repo;
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await settle(tester);
}

void main() {
  test('ipucu metinleri tasarımdaki gibidir', () {
    expect(hintMessages, {
      HintId.homeAdd: 'Deneme sonucunu buradan ekle.',
      HintId.attemptsFilters: 'Denemelerini türe göre süz ya da takvimde gör.',
      HintId.analysisChips: 'Ders seç, hangi konularda fire verdiğini gör.',
      HintId.entryReasons:
          'Hatanın sebebini seçmek isteğe bağlı ama analizi güçlendirir.',
    });
  });

  testWidgets('ana sayfada + ipucu görünür, Tamam ile kapanır ve geri gelmez', (
    tester,
  ) async {
    final repo = await openWithHints(tester);
    expect(find.text(msg(HintId.homeAdd)), findsOneWidget);

    await tester.tap(find.text('Tamam'));
    await settle(tester);
    expect(find.text(msg(HintId.homeAdd)), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await openWithHints(tester, repository: repo);
    expect(find.text(msg(HintId.homeAdd)), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('İpuçlarını kapat tüm ipuçlarını kapatır', (tester) async {
    final repo = await openWithHints(tester);
    await tester.tap(find.text('İpuçlarını kapat'));
    await settle(tester);

    await openTab(tester, 'Denemeler');
    expect(find.text(msg(HintId.attemptsFilters)), findsNothing);
    await openTab(tester, 'Analiz');
    expect(find.text(msg(HintId.analysisChips)), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('ipucu yalnızca görünen sayfada çıkar', (tester) async {
    final repo = await openWithHints(tester);
    expect(find.text(msg(HintId.analysisChips)), findsNothing);
    expect(find.text(msg(HintId.attemptsFilters)), findsNothing);

    await openTab(tester, 'Denemeler');
    expect(find.text(msg(HintId.attemptsFilters)), findsOneWidget);
    expect(find.text(msg(HintId.homeAdd)), findsNothing);

    await tester.tap(find.byTooltip('Deneme ekle'));
    await settle(tester);
    expect(find.text(msg(HintId.attemptsFilters)), findsNothing);
    expect(find.text(msg(HintId.homeAdd)), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('deneme girişinde sebepler ipucu bir kez görünür', (
    tester,
  ) async {
    final repo = memoryRepository();
    // Yalnızca sebepler ipucu açık kalsın.
    await tester.runAsync(() async {
      await repo.saveProfile(sampleProfile);
      for (final id in HintId.values) {
        if (id != HintId.entryReasons) {
          await repo.setSetting(hintSettingKey(id), 'seen');
        }
      }
    });
    await openWithHints(tester, repository: repo);

    await toTopics(tester);
    await markTopicTwice(tester);
    await settle(tester);

    expect(find.text(msg(HintId.entryReasons)), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('İpuçlarını yeniden göster hepsini geri getirir', (tester) async {
    final repo = await openWithHints(tester);
    await tester.tap(find.text('İpuçlarını kapat'));
    await settle(tester);

    await tester.tap(find.byTooltip('Profil'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('İpuçlarını yeniden göster'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapButton(tester, 'İpuçlarını yeniden göster');
    await tester.tap(find.byTooltip('Geri'));
    await settle(tester);

    expect(find.text(msg(HintId.homeAdd)), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('dar ekranda baloncuklar taşmaz', (tester) async {
    final repo = await openWithHints(tester);
    expect(find.text(msg(HintId.homeAdd)), findsOneWidget);
    expect(tester.takeException(), isNull);

    await openTab(tester, 'Denemeler');
    expect(find.text(msg(HintId.attemptsFilters)), findsOneWidget);
    expect(tester.takeException(), isNull);

    await openTab(tester, 'Analiz');
    expect(find.text(msg(HintId.analysisChips)), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('+ ipucu yalnızca + butonunu hedef alır', (tester) async {
    final repo = await openWithHints(tester);
    final anchor = find.byType(HintAnchor);
    expect(anchor, findsOneWidget);
    expect(tester.getSize(anchor).width, lessThan(100));
    expect(
      find.descendant(of: anchor, matching: find.byTooltip('Deneme ekle')),
      findsOneWidget,
    );
    await disposeApp(tester, repo);
  });

  testWidgets('kapatılmadan geçilen ipucu sonraki açılışta çıkmaz', (
    tester,
  ) async {
    final repo = await openWithHints(tester);
    expect(find.text(msg(HintId.homeAdd)), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await openWithHints(tester, repository: repo);
    expect(find.text(msg(HintId.homeAdd)), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('hedef kaydırılınca baloncuk yeniden yerleşir', (tester) async {
    final repo = memoryRepository();
    final controller = HintsController(repo, enabled: true);
    // Hedef 1000'de; 700 kaydırınca ekranın üst yarısında (y=300) kalır.
    final scroll = ScrollController(initialScrollOffset: 700);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<HintsController>.value(
        value: controller,
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              controller: scroll,
              children: const [
                SizedBox(height: 1000),
                HintAnchor(
                  id: HintId.entryReasons,
                  child: SizedBox(height: 40, child: Text('Sebepler')),
                ),
                SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    final bubble = find.text(msg(HintId.entryReasons));
    final target = find.text('Sebepler');
    expect(bubble, findsOneWidget);
    expect(
      tester.getTopLeft(bubble).dy,
      greaterThan(tester.getBottomLeft(target).dy),
    );

    // Hedef ekranın alt yarısına (y=600) iner: baloncuk üste geçmeli.
    scroll.jumpTo(400);
    await settle(tester);
    expect(
      tester.getBottomLeft(bubble).dy,
      lessThan(tester.getTopLeft(target).dy),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    await settle(tester);
    await tester.runAsync(repo.close);
  });

  testWidgets('hintsEnabled kapalıyken ipucu çıkmaz', (tester) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);
    expect(find.text(msg(HintId.homeAdd)), findsNothing);
    await disposeApp(tester, repo);
  });
}
