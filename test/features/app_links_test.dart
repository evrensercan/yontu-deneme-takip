import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/app.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/features/profile/app_links_service.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

class FakeLinks implements AppLinksService {
  FakeLinks({this.storeOpens = true});

  final bool storeOpens;
  int shareCount = 0;
  int storeCount = 0;

  @override
  Future<void> shareApp() async => shareCount++;

  @override
  Future<bool> openStorePage() async {
    storeCount++;
    return storeOpens;
  }
}

Future<AppRepository> openProfileWith(
  WidgetTester tester,
  FakeLinks links,
) async {
  final repo = memoryRepository();
  await tester.runAsync(() => repo.saveProfile(sampleProfile));
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(YksApp(repository: repo, appLinks: links));
  await settle(tester);
  await tester.tap(find.byTooltip('Profil'));
  await settle(tester);
  return repo;
}

Future<void> tapProfileButton(WidgetTester tester, String label) async {
  await tester.scrollUntilVisible(
    find.text(label),
    200,
    scrollable: find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tapButton(tester, label);
}

void main() {
  testWidgets('profilde Uygulamayı paylaş butonu shareApp çağırır', (
    tester,
  ) async {
    final links = FakeLinks();
    final repo = await openProfileWith(tester, links);

    await tapProfileButton(tester, 'Uygulamayı paylaş');

    expect(links.shareCount, 1);
    await disposeApp(tester, repo);
  });

  testWidgets('Puan ver mağaza sayfasını açar', (tester) async {
    final links = FakeLinks();
    final repo = await openProfileWith(tester, links);

    await tapProfileButton(tester, 'Puan ver');

    expect(links.storeCount, 1);
    expect(find.text('Bağlantı açılamadı'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('mağaza açılamazsa uyarı gösterir', (tester) async {
    final links = FakeLinks(storeOpens: false);
    final repo = await openProfileWith(tester, links);

    await tapProfileButton(tester, 'Puan ver');

    expect(find.text('Bağlantı açılamadı'), findsOneWidget);
    await disposeApp(tester, repo);
  });
}
