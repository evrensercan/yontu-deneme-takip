import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/design/components/app_bottom_nav.dart';
import 'package:yks_deneme_takip/design/tokens.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

void main() {
  testWidgets('uygulama Türkçe yerel ayarla ve temayla açılır', (tester) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);

    final context = tester.element(find.text('Merhaba, Deniz'));
    expect(Localizations.localeOf(context), const Locale('tr', 'TR'));
    expect(Theme.of(context).colorScheme.primary, AppColors.primary);
    await disposeApp(tester, repo);
  });

  testWidgets('alt menü sekmeler arasında gezer', (tester) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);

    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    expect(find.text('Henüz deneme yok'), findsOneWidget);

    await tester.tap(find.text('Analiz').last);
    await settle(tester);
    expect(find.text('Analiz için deneme ekle'), findsOneWidget);

    await tester.tap(find.text('Ana Sayfa'));
    await tester.pumpAndSettle();
    expect(find.text('Merhaba, Deniz'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('İlk Kurulum ve Deneme Ekle üzerinde alt menü gizlenir', (
    tester,
  ) async {
    final repo = memoryRepository();
    await pumpApp(tester, repo);
    expect(find.byType(AppBottomNav), findsNothing);
    await disposeApp(tester, repo);

    final saved = memoryRepository();
    await tester.runAsync(() => saved.saveProfile(sampleProfile));
    await pumpApp(tester, saved);
    expect(find.byType(AppBottomNav), findsOneWidget);
    await tester.tap(find.byTooltip('Deneme ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Deneme bilgisi'), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
    await disposeApp(tester, saved);
  });

  testWidgets('Android geri tuşu alt sekmeden Ana Sayfaya döner', (
    tester,
  ) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);

    await tester.tap(find.text('Analiz').last);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Merhaba, Deniz'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('Deneme Ekle sonucundan Analiz sekmesine geçilir', (
    tester,
  ) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);

    await tester.tap(find.byTooltip('Deneme ekle'));
    await tester.pumpAndSettle();
    await settle(tester);
    await tapButton(tester, 'Devam');
    await tester.enterText(fieldIn('tyt.turkce-correct'), '10');
    await tester.pump();
    await tapButton(tester, 'Devam');
    await tapButton(tester, 'Kaydet');
    await tapButton(tester, 'Analizi gör');

    expect(find.text('Net gelişimi'), findsOneWidget);
    expect(find.byType(AppBottomNav), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
