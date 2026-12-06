import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/app.dart';
import 'package:yks_deneme_takip/app/intro_splash.dart';
import 'package:yks_deneme_takip/data/app_database.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:drift/native.dart';
import 'package:yks_deneme_takip/design/components/yontu_mark.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Finder get introLogo => find.descendant(
  of: find.byType(IntroSplash),
  matching: find.byType(YontuMark),
);

Future<void> pumpIntroApp(WidgetTester tester, AppRepository repo) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(YksApp(repository: repo, showIntro: true));
}

void main() {
  testWidgets('açılışta logo ve Yontu yazısı görünür, sonra kalkar', (
    tester,
  ) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpIntroApp(tester, repo);
    await tester.pump(const Duration(milliseconds: 100));

    expect(introLogo, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(IntroSplash),
        matching: find.text('Yontu'),
      ),
      findsOneWidget,
    );

    await settle(tester);
    await tester.pump(const Duration(milliseconds: 1500));
    await settle(tester);

    expect(introLogo, findsNothing);
    expect(find.text('Merhaba, Deniz'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('animasyonlar kapalıysa katman hemen kalkar', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpIntroApp(tester, repo);
    await tester.pump();

    expect(introLogo, findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('profil açılamazsa animasyon sonrası hata ekranı görünür', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = AppRepository(db);
    await tester.runAsync(
      () => db
          .into(db.profiles)
          .insert(ProfilesCompanion.insert(id: 'me', payload: '{bozuk')),
    );
    await pumpIntroApp(tester, repo);
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 1500));
    await settle(tester);

    expect(introLogo, findsNothing);
    expect(find.text('Veriler açılamadı'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
