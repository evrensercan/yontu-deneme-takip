import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/design/components/topic_counter_chip.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Future<AppRepository> openEntry(WidgetTester tester) async {
  final repo = memoryRepository();
  await tester.runAsync(() => repo.saveProfile(sampleProfile));
  await pumpApp(tester, repo);
  await tester.tap(find.byTooltip('Deneme ekle'));
  await settle(tester);
  return repo;
}

Future<void> enter(WidgetTester tester, String subject, int d, int y) async {
  await tester.enterText(fieldIn('$subject-correct'), '$d');
  await tester.enterText(fieldIn('$subject-wrong'), '$y');
  await tester.pump();
}

String netOf(WidgetTester tester, String subject) =>
    tester.widget<Text>(find.byKey(ValueKey('$subject-net'))).data!;

void main() {
  testWidgets('Türkçe 32 doğru 8 yanlışta 30 net ve 0 boş gösterir', (
    tester,
  ) async {
    final repo = await openEntry(tester);
    await tapButton(tester, 'Devam');
    await enter(tester, 'tyt.turkce', 32, 8);
    expect(netOf(tester, 'tyt.turkce'), '30');
    expect(find.text('0 boş'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('TYT Fizik sınırı aşınca Devam pasif olur', (tester) async {
    final repo = await openEntry(tester);
    await tapButton(tester, 'Devam');
    await enter(tester, 'tyt.fizik', 5, 3);
    expect(filledButton(tester, 'Devam').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('boş deneme ile ilerlenemez', (tester) async {
    final repo = await openEntry(tester);
    await tapButton(tester, 'Devam');
    expect(filledButton(tester, 'Devam').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('Din satırı giriş etiketiyle görünür', (tester) async {
    final repo = await openEntry(tester);
    await tapButton(tester, 'Devam');
    expect(find.text('Din / Ek Felsefe'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('AYT profil alanıyla gelir, deneme alanı profili değiştirmez', (
    tester,
  ) async {
    final repo = await openEntry(tester);
    await tester.tap(find.text('AYT'));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Devam');
    expect(find.byKey(const ValueKey('ayt.edebiyat-net')), findsOneWidget);
    expect(find.byKey(const ValueKey('ayt.fizik-net')), findsNothing);
    await tester.tap(find.byTooltip('Geri'));
    await settle(tester);

    await tester.ensureVisible(find.text('Sayısal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sayısal'));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Devam');
    expect(find.byKey(const ValueKey('ayt.fizik-net')), findsOneWidget);
    expect(find.byKey(const ValueKey('ayt.edebiyat-net')), findsNothing);
    final profile = await tester.runAsync(repo.getProfile);
    expect(profile!.track, Track.ea);
    await disposeApp(tester, repo);
  });

  testWidgets('TYT ve branşta alan seçici görünmez', (tester) async {
    final repo = await openEntry(tester);
    expect(find.text('Sayısal'), findsNothing);
    await tester.tap(find.text('AYT'));
    await tester.pumpAndSettle();
    expect(find.text('Sayısal'), findsOneWidget);
    await tester.tap(find.text('Branş'));
    await tester.pumpAndSettle();
    expect(find.text('Sayısal'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('AYT Kimya branşı 13 soruyla gelir ve tek satır görünür', (
    tester,
  ) async {
    final repo = await openEntry(tester);
    await tester.tap(find.text('AYT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Branş'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kimya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kimya'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('branch-question-count')),
        matching: find.text('13'),
      ),
      findsOneWidget,
    );
    await tapButton(tester, 'Devam');
    expect(find.byKey(const ValueKey('ayt.kimya-net')), findsOneWidget);
    expect(find.byKey(const ValueKey('ayt.matematik-net')), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('branş soru sayısı 0 veya 201 ise Devam pasif olur', (
    tester,
  ) async {
    final repo = await openEntry(tester);
    await tester.tap(find.text('Branş'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(fieldIn('branch-question-count'));
    await tester.enterText(fieldIn('branch-question-count'), '201');
    await tester.pump();
    expect(filledButton(tester, 'Devam').onPressed, isNull);
    await tester.enterText(fieldIn('branch-question-count'), '0');
    await tester.pump();
    expect(filledButton(tester, 'Devam').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('branş soru sınırı girilen sayıya göre çalışır', (tester) async {
    final repo = await openEntry(tester);
    await tester.tap(find.text('Branş'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(fieldIn('branch-question-count'));
    await tester.enterText(fieldIn('branch-question-count'), '20');
    await tester.pump();
    await tapButton(tester, 'Devam');
    await enter(tester, 'tyt.turkce', 15, 6);
    expect(filledButton(tester, 'Devam').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('yarım deneme yeniden açılınca değerlerle döner', (tester) async {
    final repo = await openEntry(tester);
    await tapButton(tester, 'Devam');
    await enter(tester, 'tyt.turkce', 32, 8);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    final draft = await tester.runAsync(repo.getDraft);
    expect(draft!.attempt.results.first.correct, 32);
    expect(draft.step, 2);
    await disposeApp(tester, repo);
  });

  testWidgets('konu sayacı artar, azalır ve sınırı aşmaz', (tester) async {
    final repo = await openEntry(tester);
    await tapButton(tester, 'Devam');
    await enter(tester, 'tyt.turkce', 30, 2);
    await tapButton(tester, 'Devam');
    final chip = find.widgetWithText(TopicCounterChip, 'Sözcükte Anlam');
    await tester.tap(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.tap(chip);
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Sözcükte Anlam azalt'));
    await tester.pump();
    expect(find.text('1 / 2'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('kayıt sonrası sonuç görünür, deneme yazılır, taslak silinir', (
    tester,
  ) async {
    final repo = await openEntry(tester);
    await tapButton(tester, 'Devam');
    await enter(tester, 'tyt.turkce', 30, 2);
    await tapButton(tester, 'Devam');
    await tester.tap(find.text('Sözcükte Anlam'));
    await tester.pump();
    await tapButton(tester, 'Kaydet');

    expect(find.text('Toplam net'), findsOneWidget);
    final attempts = await tester.runAsync(repo.listAttempts);
    final draft = await tester.runAsync(repo.getDraft);
    expect(attempts!.single.kind, AttemptKind.general);
    expect(attempts.single.results.first.topicMisses.single.wrong, 1);
    expect(draft, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('giriş ekranları 1,3 yazı ölçeğinde taşmaz', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = await openEntry(tester);
    expect(tester.takeException(), isNull);
    await tapButton(tester, 'Devam');
    await enter(tester, 'tyt.turkce', 30, 2);
    expect(tester.takeException(), isNull);
    await tapButton(tester, 'Devam');
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });
}
