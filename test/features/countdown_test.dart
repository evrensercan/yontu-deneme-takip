import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/exam_calendar.dart';
import 'package:yks_deneme_takip/shared/dates.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

void main() {
  test('gün farkı yerel günlerle hesaplanır', () {
    expect(daysBetween('2026-11-24', '2027-06-19'), 207);
    expect(daysBetween('2027-03-27', '2027-03-29'), 2);
  });

  test('geri sayım metni', () {
    expect(countdownText('2026-11-24'), "YKS'ye 207 gün");
    expect(countdownText('2027-06-18'), "YKS'ye 1 gün");
    expect(countdownText('2027-06-19'), 'YKS bugün, başarılar!');
    expect(countdownText('2027-06-20'), isNull);
  });

  testWidgets('ana sayfa geri sayımı gösterir', (tester) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);
    final expected = countdownText(toLocalDateString(DateTime.now()));
    if (expected != null) expect(find.text(expected), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('giriş ekranındaki bilgi düğmesi net formülünü açıklar', (
    tester,
  ) async {
    final repo = memoryRepository();
    await tester.runAsync(() => repo.saveProfile(sampleProfile));
    await pumpApp(tester, repo);
    await tester.tap(find.byTooltip('Deneme ekle'));
    await settle(tester);
    await tapButton(tester, 'Devam');
    await tester.tap(find.byTooltip('Net nasıl hesaplanır?'));
    await settle(tester);
    expect(find.textContaining('Doğru − Yanlış ÷ 4'), findsOneWidget);
    expect(find.textContaining('28 net'), findsOneWidget);
    await tester.tap(find.text('Tamam'));
    await settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    await disposeApp(tester, repo);
  });
}
