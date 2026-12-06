import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/design/components/app_button.dart';
import 'package:yks_deneme_takip/design/components/app_segmented_control.dart';
import 'package:yks_deneme_takip/design/components/confirm_dialog.dart';
import 'package:yks_deneme_takip/design/components/delta_badge.dart';
import 'package:yks_deneme_takip/design/components/net_number_field.dart';
import 'package:yks_deneme_takip/design/components/topic_counter_chip.dart';
import 'package:yks_deneme_takip/design/components/yontu_mark.dart';
import 'package:yks_deneme_takip/design/design_showcase_page.dart';
import 'package:yks_deneme_takip/design/theme.dart';
import 'package:yks_deneme_takip/design/tokens.dart';

Widget host(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('AppButton ana varyantı 48 dp ve lacivert yazılıdır', (
    tester,
  ) async {
    await tester.pumpWidget(host(AppButton(label: 'Kaydet', onPressed: () {})));
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
    final style = DefaultTextStyle.of(
      tester.element(find.text('Kaydet')),
    ).style;
    expect(style.color, AppColors.onPrimary);
  });

  testWidgets('TopicCounterChip dokundukça artırır', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        TopicCounterChip(
          label: 'Paragraf',
          count: 0,
          atLimit: false,
          onIncrement: () => taps++,
          onDecrement: () {},
        ),
      ),
    );
    await tester.tap(find.text('Paragraf'));
    expect(taps, 1);
  });

  testWidgets('TopicCounterChip sınırda artırmaz', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        TopicCounterChip(
          label: 'Paragraf',
          count: 2,
          atLimit: true,
          onIncrement: () => taps++,
          onDecrement: () {},
        ),
      ),
    );
    await tester.tap(find.text('Paragraf'));
    expect(taps, 0);
  });

  testWidgets('TopicCounterChip sayaç 0 iken eksi düğmesi göstermez', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        TopicCounterChip(
          label: 'Paragraf',
          count: 0,
          atLimit: false,
          onIncrement: () {},
          onDecrement: () {},
        ),
      ),
    );
    expect(find.byTooltip('Paragraf azalt'), findsNothing);
  });

  testWidgets('TopicCounterChip eksi düğmesi azaltır', (tester) async {
    var decrements = 0;
    await tester.pumpWidget(
      host(
        TopicCounterChip(
          label: 'Paragraf',
          count: 3,
          atLimit: false,
          onIncrement: () {},
          onDecrement: () => decrements++,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Paragraf azalt'));
    expect(decrements, 1);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('AppSegmentedControl seçili durumu semantics ile sunar', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    String? selected;
    await tester.pumpWidget(
      host(
        AppSegmentedControl<String>(
          label: 'Sınav',
          options: const [
            SegmentOption('TYT', 'TYT'),
            SegmentOption('AYT', 'AYT'),
          ],
          value: 'TYT',
          onChanged: (value) => selected = value,
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('TYT')),
      isSemantics(label: 'TYT', isSelected: true),
    );
    await tester.tap(find.text('AYT'));
    expect(selected, 'AYT');
    handle.dispose();
  });

  Widget segmented({bool expand = true}) => AppSegmentedControl<int>(
    label: 'Sınav',
    expand: expand,
    options: const [SegmentOption(0, 'TYT'), SegmentOption(1, 'AYT')],
    value: 0,
    onChanged: (_) {},
  );

  testWidgets(
    'AppSegmentedControl seçili parça açık zeminli, 48 dp dokunulur',
    (tester) async {
      await tester.pumpWidget(host(segmented()));
      final material = tester.widget<Material>(
        find
            .ancestor(of: find.text('TYT'), matching: find.byType(Material))
            .first,
      );
      expect(material.color, AppColors.surface);
      // Seçim yalnız açık zeminle değil, petrol kenar ve yazıyla da belli olur.
      expect((material.shape! as StadiumBorder).side.color, AppColors.primary);
      expect(
        tester.widget<Text>(find.text('TYT')).style!.color,
        AppColors.primary,
      );
      final tap = find.ancestor(
        of: find.text('AYT'),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(tap).height, greaterThanOrEqualTo(48));
    },
  );

  testWidgets('AppSegmentedControl expand false iken içeriğe göre daralır', (
    tester,
  ) async {
    await tester.pumpWidget(host(segmented(expand: false)));
    expect(
      tester.getSize(find.byType(AppSegmentedControl<int>)).width,
      lessThan(300),
    );
  });

  testWidgets('DeltaBadge artış ve düşüşü metin ve ikonla anlatır', (
    tester,
  ) async {
    await tester.pumpWidget(host(const DeltaBadge(value: 2.5)));
    expect(find.text('+2,5'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);

    await tester.pumpWidget(host(const DeltaBadge(value: -1.25)));
    expect(find.text('−1,25'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
  });

  testWidgets('NetNumberField sayı girişini bildirir ve hatayı gösterir', (
    tester,
  ) async {
    int? value;
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 120,
          child: NetNumberField(
            label: 'Doğru',
            value: 0,
            max: 40,
            error: 'En fazla 40',
            onChanged: (next) => value = next,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '32');
    expect(value, 32);
    expect(find.text('En fazla 40'), findsOneWidget);
  });

  testWidgets('showConfirmDialog vazgeçince false döner', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showConfirmDialog(
                context,
                title: 'Silinsin mi?',
                body: 'Bu işlem geri alınamaz.',
                confirmLabel: 'Sil',
              );
            },
            child: const Text('Aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('Vitrin 360 dp ve 1,3 yazı ölçeğinde taşmaz', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const DesignShowcasePage()),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Tasarım Vitrini'), findsOneWidget);
  });

  test('YontuMarkPainter ilerleme değişince yeniden çizer', () {
    expect(
      const YontuMarkPainter(
        progress: 0,
      ).shouldRepaint(const YontuMarkPainter(progress: 1)),
      isTrue,
    );
  });

  testWidgets('YontuMark istenen boyutta logo olarak okunur', (tester) async {
    await tester.pumpWidget(host(const YontuMark(size: 64)));
    expect(tester.getSize(find.byType(YontuMark)), const Size(64, 64));
    expect(find.bySemanticsLabel('Yontu logosu'), findsOneWidget);
  });
}
