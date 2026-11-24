import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/design/contrast.dart';
import 'package:yks_deneme_takip/design/theme.dart';
import 'package:yks_deneme_takip/design/tokens.dart';

void main() {
  test('petrol buton krem içerikle AAA geçer', () {
    expect(AppColors.primary, const Color(0xFF0E5E5A));
    expect(
      contrastRatio(AppColors.primary, AppColors.onPrimary),
      greaterThanOrEqualTo(7),
    );
  });

  test('petrol kart üstündeki yazılar AA geçer', () {
    expect(
      contrastRatio(AppColors.onDarkMuted, AppColors.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(AppColors.onAccent, AppColors.accent),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('metin ve durum renkleri zeminde AA geçer', () {
    for (final color in [
      AppColors.ink,
      AppColors.inkMuted,
      AppColors.up,
      AppColors.down,
    ]) {
      expect(contrastRatio(color, AppColors.bg), greaterThanOrEqualTo(4.5));
    }
  });

  test('kontrast hesabı bilinen siyah beyaz oranını verir', () {
    expect(
      contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21, 0.001),
    );
  });

  test('tema ana aksiyonda sarı ve lacivert kullanır', () {
    final scheme = buildAppTheme().colorScheme;
    expect(scheme.primary, AppColors.primary);
    expect(scheme.onPrimary, AppColors.onPrimary);
    expect(buildAppTheme().scaffoldBackgroundColor, AppColors.bg);
  });

  testWidgets('seçili ders etiketi açık zeminde lacivert yazılıdır', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ChoiceChip(
            label: const Text('Kimya'),
            selected: true,
            selectedColor: AppColors.primarySoft,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    final style = DefaultTextStyle.of(tester.element(find.text('Kimya'))).style;
    expect(style.color, AppColors.ink);
    expect(buildAppTheme().chipTheme.checkmarkColor, AppColors.ink);
  });

  test('gövde metni en az 16 sp olur', () {
    final text = buildAppTheme().textTheme;
    expect(text.bodyLarge!.fontSize, greaterThanOrEqualTo(16));
    expect(text.bodyMedium!.fontSize, greaterThanOrEqualTo(16));
  });
}
