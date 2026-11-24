import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Future<void> goToTargets(WidgetTester tester) async {
  await tester.enterText(fieldIn('onboarding-name'), 'Deniz');
  await tester.pump();
  await tapButton(tester, 'Devam');
  await tester.tap(find.text('Eşit Ağırlık'));
  await tester.pump();
  await tapButton(tester, 'Devam');
}

void main() {
  testWidgets('profil yoksa İlk Kurulum açılır', (tester) async {
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    expect(find.text('Adın ne?'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('ad boşken Devam pasiftir', (tester) async {
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    expect(filledButton(tester, 'Devam').onPressed, isNull);
    await tester.enterText(fieldIn('onboarding-name'), '   ');
    await tester.pump();
    expect(filledButton(tester, 'Devam').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('TYT hedefi 121 ve AYT hedefi 81 kabul edilmez', (tester) async {
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    await goToTargets(tester);

    await tester.enterText(fieldIn('target-tyt'), '121');
    await tester.enterText(fieldIn('target-ayt'), '81');
    await tester.pump();

    expect(find.text('En fazla 120'), findsOneWidget);
    expect(find.text('En fazla 80'), findsOneWidget);
    expect(filledButton(tester, 'Başla').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('hedef boş bırakılamaz', (tester) async {
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    await goToTargets(tester);
    await tester.enterText(fieldIn('target-tyt'), '90');
    await tester.pump();
    expect(filledButton(tester, 'Başla').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('ad, alan ve iki hedef kaydedilir, Ana Sayfa açılır', (
    tester,
  ) async {
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    await goToTargets(tester);
    await tester.enterText(fieldIn('target-tyt'), '90');
    await tester.enterText(fieldIn('target-ayt'), '60');
    await tester.pump();
    await tapButton(tester, 'Başla');

    final profile = await tester.runAsync(repo.getProfile);
    expect(
      profile,
      isA<Profile>()
          .having((p) => p.name, 'name', 'Deniz')
          .having((p) => p.track, 'track', Track.ea)
          .having((p) => p.targets[ExamType.tyt], 'tyt', 90)
          .having((p) => p.targets[ExamType.ayt], 'ayt', 60),
    );
    expect(find.text('Merhaba, Deniz'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('geri düğmesi önceki adıma döner ve girilen ad korunur', (
    tester,
  ) async {
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    await tester.enterText(fieldIn('onboarding-name'), 'Deniz');
    await tester.pump();
    await tapButton(tester, 'Devam');
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('Deniz'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('kayıtlı profil varsa kurulum atlanır', (tester) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);
    expect(find.text('Adın ne?'), findsNothing);
    expect(find.text('Merhaba, Deniz'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('kurulum 1,3 yazı ölçeğinde taşmaz', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    expect(tester.takeException(), isNull);
    await goToTargets(tester);
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });
}
