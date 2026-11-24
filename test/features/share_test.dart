import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/app/app.dart';
import 'package:yks_deneme_takip/app/brand.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/features/share/share_service.dart';

import '../data/data_fixtures.dart';
import '../domain/publishers_test.dart' show withNet;
import 'app_test_helpers.dart';

class FakeShare implements ShareService {
  Uint8List? png;
  String? fileName;

  @override
  Future<void> shareImage(Uint8List png, String fileName) async {
    this.png = png;
    this.fileName = fileName;
  }
}

Future<AppRepository> openShare(
  WidgetTester tester,
  FakeShare share,
  List<Attempt> attempts,
) async {
  final repo = memoryRepository();
  await tester.runAsync(() async {
    await repo.saveProfile(sampleProfile);
    for (final attempt in attempts) {
      await repo.saveAttempt(attempt);
    }
  });
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(YksApp(repository: repo, shareService: share));
  await settle(tester);
  await tester.tap(find.text('Denemeler').last);
  await settle(tester);
  await tester.tap(find.text('20 Kasım'));
  await settle(tester);
  await tester.tap(find.byTooltip('Paylaş'));
  await settle(tester);
  return repo;
}

void main() {
  testWidgets(
    'paylaşım kartı net, fark ve uygulama adını gösterir, adı gizler',
    (tester) async {
      final repo = await openShare(tester, FakeShare(), [
        withNet('a', '2026-11-10', null, 20),
        withNet('b', '2026-11-20', null, 24),
      ]);
      expect(find.text('24'), findsOneWidget);
      expect(find.text('+4'), findsOneWidget);
      expect(find.text(appBrandName), findsOneWidget);
      expect(find.text('Deniz'), findsNothing);
      await tester.tap(find.text('Adımı göster'));
      await settle(tester);
      expect(find.text('Deniz'), findsOneWidget);
      await disposeApp(tester, repo);
    },
  );

  testWidgets('kart sistem yazı ölçeğinden etkilenmez, 100+ net taşmaz', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final base = withNet('b', '2026-11-20', null, 0);
    final big = base.copyWith(
      results: [
        for (final r in base.results)
          r.copyWith(correct: r.questionCount - 1, wrong: 1),
      ],
    );
    final repo = await openShare(tester, FakeShare(), [big]);
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });

  testWidgets('Paylaş düğmesi PNG görseli tarihli adla verir', (tester) async {
    final share = FakeShare();
    final repo = await openShare(tester, share, [
      withNet('b', '2026-11-20', null, 24),
    ]);
    await tester.tap(find.widgetWithText(FilledButton, 'Paylaş'));
    for (var i = 0; i < 5 && share.png == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(share.fileName, 'deneme-takip-2026-11-20.png');
    expect(share.png, isNotEmpty);
    // PNG imzası.
    expect(share.png!.sublist(1, 4), [0x50, 0x4E, 0x47]);
    await disposeApp(tester, repo);
  });
}
