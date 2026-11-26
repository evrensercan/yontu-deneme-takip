import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/design/components/topic_counter_chip.dart';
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

final topic = getSubject('tyt.matematik')!.topicGroups.first.topics.first;
final rowKey = ValueKey('tyt.matematik-${topic.id}-reason');

Finder topicChip() => find.widgetWithText(TopicCounterChip, topic.name);

Finder reasonChip(String label) => find.descendant(
  of: find.byKey(rowKey),
  matching: find.widgetWithText(TopicCounterChip, label),
);

int reasonCount(WidgetTester tester, String label) =>
    tester.widget<TopicCounterChip>(reasonChip(label)).count;

Future<void> toTopics(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Deneme ekle'));
  await settle(tester);
  await tapButton(tester, 'Devam');
  await tester.enterText(fieldIn('tyt.matematik-correct'), '30');
  await tester.enterText(fieldIn('tyt.matematik-wrong'), '2');
  await tester.pump();
  await tapButton(tester, 'Devam');
}

Future<void> tapReason(WidgetTester tester, String label) async {
  await tester.ensureVisible(reasonChip(label));
  await tester.pumpAndSettle();
  await tester.tap(reasonChip(label));
  await tester.pump();
}

Future<void> markTopicTwice(WidgetTester tester) async {
  await tester.tap(topicChip());
  await tester.pump();
  await tester.tap(topicChip());
  await tester.pump();
}

void main() {
  testWidgets('konu işaretlenince sebep satırı çıkar ve kaydedilir', (
    tester,
  ) async {
    final repo = await open(tester, const []);
    await toTopics(tester);
    expect(find.byKey(const ValueKey('tyt.matematik-reasons')), findsNothing);
    await markTopicTwice(tester);
    expect(find.byKey(const ValueKey('tyt.matematik-reasons')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(rowKey), matching: find.text('0 / 2')),
      findsOneWidget,
    );
    await tapReason(tester, 'Dikkat hatası');
    await tapReason(tester, 'Dikkat hatası');
    expect(
      find.descendant(of: find.byKey(rowKey), matching: find.text('2 / 2')),
      findsOneWidget,
    );
    // Sınırda diğer sebep artmaz.
    await tapReason(tester, 'Bilgi eksiği');
    expect(reasonCount(tester, 'Bilgi eksiği'), 0);
    await tapButton(tester, 'Kaydet');
    final saved = (await tester.runAsync(repo.listAttempts))!.single;
    final miss = saved.results
        .firstWhere((r) => r.subjectId == 'tyt.matematik')
        .topicMisses
        .single;
    expect(miss.errorTypes, {ErrorType.attention: 2});
    await disposeApp(tester, repo);
  });

  testWidgets('Hata türü sekmesi yoktur, sebepler Boş sekmesinde de görünür', (
    tester,
  ) async {
    final repo = await open(tester, const []);
    await toTopics(tester);
    expect(find.text('Hata türü'), findsNothing);
    await tester.tap(topicChip());
    await tester.pump();
    await tester.tap(find.text('Boş'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('tyt.matematik-reasons')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const ValueKey('tyt.matematik-reasons')), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('konu azaltılınca sebep kırpılır', (tester) async {
    final repo = await open(tester, const []);
    await toTopics(tester);
    await markTopicTwice(tester);
    await tapReason(tester, 'Dikkat hatası');
    await tapReason(tester, 'Süre yetmedi');
    await tester.ensureVisible(find.byTooltip('${topic.name} azalt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('${topic.name} azalt'));
    await tester.pump();
    expect(reasonCount(tester, 'Süre yetmedi'), 0);
    expect(reasonCount(tester, 'Dikkat hatası'), 1);
    await tester.tap(find.byTooltip('${topic.name} azalt'));
    await tester.pump();
    expect(find.byKey(const ValueKey('tyt.matematik-reasons')), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('netler düşünce eski ders düzeyi hata türleri kırpılır', (
    tester,
  ) async {
    final repo = await open(tester, [
      tagged('a', correct: 34, wrong: 6, types: const {ErrorType.knowledge: 6}),
    ]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    // 38 doğru, 2 yanlış → 0 boş, sınır 2; eski 6 tür 2'ye iner.
    await tester.enterText(fieldIn('tyt.matematik-correct'), '38');
    await tester.enterText(fieldIn('tyt.matematik-wrong'), '2');
    await tester.pump();
    await tapButton(tester, 'Devam');
    expect(find.textContaining('hata türleri yanlış ve boş'), findsNothing);
    expect(filledButton(tester, 'Kaydet').onPressed, isNotNull);
    await tapButton(tester, 'Kaydet');
    final saved = (await tester.runAsync(repo.listAttempts))!.single;
    final math = saved.results.firstWhere(
      (r) => r.subjectId == 'tyt.matematik',
    );
    expect(math.errorTypes, {ErrorType.knowledge: 2});
    await disposeApp(tester, repo);
  });

  testWidgets('konu sebepleri eklenince eski ders sayaçları çift sayılmaz', (
    tester,
  ) async {
    final repo = await open(tester, [
      tagged('a', correct: 34, wrong: 6, types: const {ErrorType.knowledge: 6}),
    ]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    await tapButton(tester, 'Devam');
    for (var i = 0; i < 6; i++) {
      await tester.tap(topicChip());
      await tester.pump();
    }
    for (var i = 0; i < 6; i++) {
      await tapReason(tester, 'Dikkat hatası');
    }
    await tapButton(tester, 'Kaydet');
    final saved = (await tester.runAsync(repo.listAttempts))!.single;
    final math = saved.results.firstWhere(
      (r) => r.subjectId == 'tyt.matematik',
    );
    expect(math.topicMisses.single.errorTypes, {ErrorType.attention: 6});
    expect(math.errorTypes, isEmpty);
    await disposeApp(tester, repo);
  });

  testWidgets('taşan değer düzeltilince eski hata türleri korunur', (
    tester,
  ) async {
    final repo = await open(tester, [
      tagged(
        'a',
        correct: 24,
        wrong: 6,
        types: const {ErrorType.knowledge: 16},
      ),
    ]);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    // Yanlışlıkla 243 yazılıp 24'e dönülür; sınır geçici olarak 6'ya iner.
    await tester.enterText(fieldIn('tyt.matematik-correct'), '243');
    await tester.pump();
    await tester.enterText(fieldIn('tyt.matematik-correct'), '24');
    // Otomatik taslak kaydının yazılmasını bekle.
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    final draft = await tester.runAsync(() => repo.getEditDraft('a'));
    final math = draft!.attempt.results.firstWhere(
      (r) => r.subjectId == 'tyt.matematik',
    );
    expect(math.errorTypes, {ErrorType.knowledge: 16});
    await tapButton(tester, 'Devam');
    await tapButton(tester, 'Kaydet');
    final saved = (await tester.runAsync(repo.listAttempts))!.single;
    expect(
      saved.results
          .firstWhere((r) => r.subjectId == 'tyt.matematik')
          .errorTypes,
      {ErrorType.knowledge: 16},
    );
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
    expect(find.textContaining('İşlem %80'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
