import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';
import '../domain/publishers_test.dart' show withNet;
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

void main() {
  testWidgets('yayın alanında önceki yayın önerilir, dokununca dolar', (
    tester,
  ) async {
    final repo = await open(tester, [
      withNet('a', '2026-11-01', '3D Yayınları', 20),
      withNet('b', '2026-11-02', 'Limit', 20),
    ]);
    await tester.tap(find.byTooltip('Deneme ekle'));
    await settle(tester);
    final field = find.widgetWithText(TextField, 'Yayın (isteğe bağlı)');
    await tester.enterText(field, '3d');
    await tester.pump();
    expect(find.widgetWithText(ActionChip, 'Limit'), findsNothing);
    await tester.tap(find.widgetWithText(ActionChip, '3D Yayınları'));
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '3D Yayınları');
    expect(find.byType(ActionChip), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('Analiz yayınları ortalama netle ve uyarıyla gösterir', (
    tester,
  ) async {
    final repo = await open(tester, [
      withNet('a', '2026-11-01', '3D Yayınları', 20),
      withNet('b', '2026-11-02', '3d yayınları', 24),
      withNet('c', '2026-11-03', 'Limit', 30),
      withNet('d', '2026-11-04', 'Limit', 34),
    ]);
    await tester.tap(find.text('Analiz').last);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.textContaining('Yayınların zorluğu'),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.text('2 deneme · ort. 32 net'), findsOneWidget);
    expect(find.text('2 deneme · ort. 22 net'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
