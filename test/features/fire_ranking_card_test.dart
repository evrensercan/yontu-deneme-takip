import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/domain/analytics.dart';
import 'package:yks_deneme_takip/domain/error_types.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/design/theme.dart';
import 'package:yks_deneme_takip/design/tokens.dart';
import 'package:yks_deneme_takip/features/analysis/fire_ranking_card.dart';

TopicPriority topic(
  String name, {
  int wrong = 0,
  int blank = 0,
  int attempts = 3,
  Map<ErrorType, int> types = const {},
}) => TopicPriority(
  topicId: 'tyt.matematik.$name',
  name: name,
  subjectId: 'tyt.matematik',
  wrong: wrong,
  blank: blank,
  attemptCount: attempts,
  score: 0,
  errorTypes: types,
);

Future<void> pumpCard(
  WidgetTester tester, {
  List<TopicPriority> topics = const [],
  List<ErrorTypeShare> shares = const [],
  bool showSubject = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: FireRankingCard(
            topics: topics,
            shares: shares,
            scope: 'Son 5 deneme',
            showSubject: showSubject,
          ),
        ),
      ),
    ),
  );
}

void main() {
  final uslu = topic(
    'Üslü Sayılar',
    wrong: 12,
    blank: 2,
    types: {
      ErrorType.attention: 10,
      ErrorType.knowledge: 2,
      ErrorType.calculation: 1,
    },
  );

  testWidgets('satırları fire sayısı ve baskın sebeple gösterir', (
    tester,
  ) async {
    await pumpCard(tester, topics: [uslu]);
    expect(find.text('En çok fire verdiğin konular'), findsOneWidget);
    expect(find.text('Son 5 deneme'), findsOneWidget);
    expect(find.text('14 fire'), findsOneWidget);
    expect(
      find.text('Matematik · 3 denemede · çoğu dikkat hatası'),
      findsOneWidget,
    );
  });

  testWidgets('showSubject false iken ders adı yazmaz', (tester) async {
    await pumpCard(tester, topics: [uslu], showSubject: false);
    expect(find.text('3 denemede · çoğu dikkat hatası'), findsOneWidget);
  });

  testWidgets('satır semantics etiketi sebep dökümünü verir', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpCard(tester, topics: [uslu]);
    expect(
      find.bySemanticsLabel(
        'Üslü Sayılar, 14 fire, bilgi 2, dikkat 10, işlem 1, sebepsiz 1. '
        'Matematik · 3 denemede · çoğu dikkat hatası',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('sebep yoksa açıklama ve dağılım görünmez', (tester) async {
    await pumpCard(tester, topics: [topic('Kümeler', wrong: 3)]);
    expect(find.text('Sebepsiz'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('sebepsiz fire okunur bir renkle çizilir', (tester) async {
    await pumpCard(tester, topics: [topic('Kümeler', wrong: 3)]);
    final colors = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((d) => (d.decoration as BoxDecoration?)?.color)
        .toSet();
    expect(colors, contains(FireRankingCard.untaggedColor));
    expect(FireRankingCard.untaggedColor, AppColors.inkMuted);
  });

  testWidgets('boş listede yönlendirme metni görünür', (tester) async {
    await pumpCard(tester);
    expect(
      find.text(
        'Denemelerde yanlış ve boşlarının konusunu işaretledikçe en çok '
        'fire verdiğin konular burada sıralanır.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('dağılım satırı ve öneri görünür', (tester) async {
    await pumpCard(
      tester,
      topics: [uslu],
      shares: const [
        ErrorTypeShare(ErrorType.attention, 6, 0.6),
        ErrorTypeShare(ErrorType.knowledge, 4, 0.4),
      ],
    );
    expect(find.text('Dikkat %60 · Bilgi %40'), findsOneWidget);
    expect(find.text(errorTypeAdvice(ErrorType.attention)), findsOneWidget);
    expect(find.text('Sebepsiz'), findsOneWidget);
  });

  testWidgets('1,3 yazı ölçeğinde 360 dp genişlikte taşmaz', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpCard(
      tester,
      topics: [uslu, topic('Çarpanlara Ayırma ve Özdeşlikler', wrong: 9)],
      shares: const [ErrorTypeShare(ErrorType.attention, 6, 1)],
    );
    expect(tester.takeException(), isNull);
  });
}
