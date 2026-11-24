import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Attempt tyt(
  String id,
  String date,
  int correct, [
  List<TopicMiss> misses = const [],
]) {
  final a = attemptOn(id, date);
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.subjectId == 'tyt.turkce'
            ? r.copyWith(
                correct: correct,
                wrong: misses.isEmpty ? 0 : 4,
                topicMisses: misses,
              )
            : r,
    ],
  );
}

Attempt kimya(String id, String date) {
  final a = createEmptyBranchAttempt(
    id: id,
    exam: ExamType.ayt,
    subjectId: 'ayt.kimya',
    questionCount: 20,
    date: date,
    now: dataNow,
  );
  return a.copyWith(results: [a.results.single.copyWith(correct: 15)]);
}

Future<AppRepository> openHome(
  WidgetTester tester,
  List<Attempt> attempts,
) async {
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
  testWidgets('deneme yoksa tek ana çağrı görünür', (tester) async {
    final repo = await openHome(tester, const []);
    expect(find.text('İlk denemeni ekle'), findsOneWidget);
    expect(find.text('Son denemeler'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('son genel deneme, fark ve kendi hedefine uzaklık görünür', (
    tester,
  ) async {
    final repo = await openHome(tester, [
      tyt('a', '2026-11-01', 20),
      tyt('b', '2026-11-08', 30),
    ]);
    expect(find.text('30'), findsWidgets);
    expect(find.text('+10'), findsWidgets);
    expect(find.textContaining('Hedef 90 net · 60 net kaldı'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('yalnızca branş varsa ana kart ders ve başarıyı gösterir', (
    tester,
  ) async {
    final repo = await openHome(tester, [kimya('k', '2026-11-08')]);
    expect(find.textContaining('Kimya'), findsWidgets);
    expect(find.textContaining('%75'), findsWidgets);
    expect(find.textContaining('Hedef'), findsNothing);
    await disposeApp(tester, repo);
  });

  testWidgets('konu verisi varsa öncelikli konu önerir', (tester) async {
    final repo = await openHome(tester, [
      tyt('a', '2026-11-08', 20, const [
        TopicMiss(topicId: 'tyt.turkce.sozcukte-anlam', wrong: 3, blank: 0),
      ]),
    ]);
    expect(find.text('Sözcükte Anlam'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('son denemelerde genel ve branş birlikte, en çok 3 kayıt', (
    tester,
  ) async {
    final repo = await openHome(tester, [
      tyt('a', '2026-11-01', 20),
      tyt('b', '2026-11-02', 21),
      kimya('k', '2026-11-03'),
      tyt('c', '2026-11-04', 22),
    ]);
    await tester.scrollUntilVisible(find.text('2 Kasım'), 200);
    expect(find.text('1 Kasım'), findsNothing);
    expect(find.text('3 Kasım'), findsOneWidget);
    await tester.tap(find.text('3 Kasım'));
    await settle(tester);
    expect(find.text('Deneme Detayı'), findsOneWidget);
    await disposeApp(tester, repo);
  });

  testWidgets('Ana Sayfa 1,3 yazı ölçeğinde taşmaz', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = await openHome(tester, [
      tyt('a', '2026-11-01', 20),
      kimya('k', '2026-11-03'),
    ]);
    expect(tester.takeException(), isNull);
    await disposeApp(tester, repo);
  });
}
