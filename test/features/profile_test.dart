import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Profil'));
  await settle(tester);
}

void main() {
  testWidgets('Profil kayıtlı bilgileri gösterir', (tester) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);
    await openProfile(tester);

    expect(find.text('Deniz'), findsOneWidget);
    expect(find.text('90'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('değişiklik kaydedilir ve Ana Sayfa adı güncellenir', (
    tester,
  ) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);
    await openProfile(tester);

    await tester.enterText(fieldIn('profile-name'), 'Ada');
    await tester.enterText(fieldIn('target-tyt'), '95');
    await tester.pump();
    await tapButton(tester, 'Kaydet');

    final profile = await tester.runAsync(repo.getProfile);
    expect(profile!.name, 'Ada');
    expect(profile.targets[ExamType.tyt], 95);
    expect(profile.createdAt, sampleProfile.createdAt);
    expect(find.text('Kaydedildi'), findsOneWidget);

    await tester.tap(find.byTooltip('Geri'));
    await settle(tester);
    expect(find.text('Merhaba, Ada'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('alan değişince eski denemeler korunur ve açıklama görünür', (
    tester,
  ) async {
    final repo = memoryRepository();
    final attempt = attemptOn(
      'eski-ayt',
      '2026-11-20',
      exam: ExamType.ayt,
      track: Track.ea,
    );
    await tester.runAsync(() async {
      await repo.saveProfile(sampleProfile);
      await repo.saveAttempt(attempt);
    });
    await pumpApp(tester, repo);
    await openProfile(tester);

    await tester.ensureVisible(find.text('Sayısal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sayısal'));
    await tester.pump();
    expect(find.textContaining('Eski denemelerin korunur'), findsOneWidget);
    await tapButton(tester, 'Kaydet');

    final profile = await tester.runAsync(repo.getProfile);
    final attempts = await tester.runAsync(repo.listAttempts);
    expect(profile!.track, Track.say);
    expect(attempts!.single.track, Track.ea);
    await disposeApp(tester, repo);
  });

  testWidgets('geçersiz hedef ve boş ad kaydedilemez', (tester) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);
    await openProfile(tester);

    await tester.enterText(fieldIn('target-ayt'), '81');
    await tester.pump();
    expect(find.text('En fazla 80'), findsOneWidget);
    expect(filledButton(tester, 'Kaydet').onPressed, isNull);

    await tester.enterText(fieldIn('target-ayt'), '60');
    await tester.enterText(fieldIn('profile-name'), ' ');
    await tester.pump();
    expect(filledButton(tester, 'Kaydet').onPressed, isNull);
    await disposeApp(tester, repo);
  });
}
