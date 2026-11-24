import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/features/analysis/net_trend_chart.dart';

void main() {
  test('eksen dar aralıktaki netlere yakınlaşır', () {
    final r = computeChartRange([60, 65, 70]);
    expect(r.low, lessThanOrEqualTo(60));
    expect(r.high, greaterThanOrEqualTo(70));
    expect(r.high - r.low, lessThanOrEqualTo(20));
    expect((r.high - r.low) / r.step, lessThanOrEqualTo(4));
  });

  test('tek değerde değer eksenin içinde kalır', () {
    final r = computeChartRange([5]);
    expect(r.low, lessThan(5));
    expect(r.high, greaterThan(5));
  });

  test('geniş aralığı kapsar', () {
    final r = computeChartRange([0, 120]);
    expect(r.low, lessThanOrEqualTo(0));
    expect(r.high, greaterThanOrEqualTo(120));
    expect((r.high - r.low) / r.step, lessThanOrEqualTo(4));
  });

  test('negatif net de kapsanır', () {
    final r = computeChartRange([-2.5, 3]);
    expect(r.low, lessThanOrEqualTo(-2.5));
    expect(r.high, greaterThanOrEqualTo(3));
  });

  testWidgets('üç noktada ortalama ve aralık dışı hedef okunur', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NetTrendChart(
            points: [
              ChartPoint('2026-11-01', 60),
              ChartPoint('2026-11-08', 64),
              ChartPoint('2026-11-15', 68),
            ],
            target: 100,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Ortalama 64 net')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Hedef 100 net')), findsOneWidget);
    semantics.dispose();
  });
}
