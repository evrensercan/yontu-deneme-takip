import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';
import '../domain/error_types_test.dart' show tagged;
import 'app_test_helpers.dart';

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

Finder inTypes(String subject, Finder finder) => find.descendant(
  of: find.byKey(ValueKey('$subject-types')),
  matching: finder,
);

void main() {
  testWidgets('hata türü işaretlenip kaydedilir', (tester) async {
    final repo = await open(tester, const []);
    await tester.tap(find.byTooltip('Deneme ekle'));
    await settle(tester);
    await tapButton(tester, 'Devam');
    await tester.enterText(fieldIn('tyt.matematik-correct'), '30');
    await tester.enterText(fieldIn('tyt.matematik-wrong'), '2');
    await tester.pump();
    await tapButton(tester, 'Devam');
    await tester.tap(find.text('Hata türü'));
    await settle(tester);
    // 2 yanlış + 8 boş = 10 sınır.
    expect(inTypes('tyt.matematik', find.text('0 / 10')), findsOneWidget);
    await tester.tap(inTypes('tyt.matematik', find.text('İşlem hatası')));
    await tester.pump();
    await tester.tap(inTypes('tyt.matematik', find.text('İşlem hatası')));
    await tester.pump();
    expect(inTypes('tyt.matematik', find.text('2 / 10')), findsOneWidget);
    await tapButton(tester, 'Kaydet');
    final saved = (await tester.runAsync(repo.listAttempts))!.single;
    final math = saved.results.firstWhere(
      (r) => r.subjectId == 'tyt.matematik',
    );
    expect(math.errorTypes, {ErrorType.calculation: 2});
    await disposeApp(tester, repo);
  });

  testWidgets('netler düşünce aşan hata türü kaydı engeller', (tester) async {
    final repo = await open(tester, [
      tagged('a', correct: 34, wrong: 6, types: const {ErrorType.knowledge: 6}),
    ]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    // 38 doğru, 2 yanlış → 0 boş, sınır 2; işaretli 6 tür aşar.
    await tester.enterText(fieldIn('tyt.matematik-correct'), '38');
    await tester.enterText(fieldIn('tyt.matematik-wrong'), '2');
    await tester.pump();
    await tapButton(tester, 'Devam');
    expect(find.textContaining('hata türleri yanlış ve boş'), findsOneWidget);
    expect(filledButton(tester, 'Kaydet').onPressed, isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('detay ve analiz hata türlerini gösterir', (tester) async {
    final repo = await open(tester, [
      tagged(
        'a',
        types: const {ErrorType.calculation: 4, ErrorType.knowledge: 1},
      ),
    ]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('İşlem hatası · 4'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Hata türleri'), findsOneWidget);
    Navigator.of(tester.element(find.text('Hata türleri'))).pop();
    await settle(tester);
    await tester.tap(find.text('Analiz').last);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.textContaining('soru pratiği'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('İşlem hatası · %80'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
