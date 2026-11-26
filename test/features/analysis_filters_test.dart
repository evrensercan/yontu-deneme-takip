import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/design/theme.dart';
import 'package:yks_deneme_takip/domain/analytics.dart';
import 'package:yks_deneme_takip/features/analysis/analysis_filters.dart';

void main() {
  test('genel özet', () {
    expect(
      analysisFilterSummary(subjectView: false, window: AnalysisWindow.last5),
      'Son 5 deneme',
    );
    expect(
      analysisFilterSummary(subjectView: false, window: AnalysisWindow.all),
      'Tüm denemeler',
    );
  });

  test('ders özeti kaynakla', () {
    expect(
      analysisFilterSummary(
        subjectView: true,
        window: AnalysisWindow.all,
        source: SubjectSource.branch,
      ),
      'Tüm sonuçlar · Branş',
    );
    expect(
      analysisFilterSummary(subjectView: true, window: AnalysisWindow.last10),
      'Son 10 sonuç',
    );
  });

  test('AYT alanı eklenir', () {
    expect(
      analysisFilterSummary(
        subjectView: false,
        window: AnalysisWindow.last10,
        aytTrack: Track.ea,
      ),
      'Son 10 deneme · EA',
    );
    expect(
      analysisFilterSummary(
        subjectView: false,
        window: AnalysisWindow.last5,
        aytTrack: Track.say,
      ),
      'Son 5 deneme · Sayısal',
    );
  });

  test('genel görünümde kaynak yazılmaz', () {
    expect(
      analysisFilterSummary(
        subjectView: false,
        window: AnalysisWindow.last5,
        source: SubjectSource.general,
      ),
      'Son 5 deneme',
    );
  });

  testWidgets('alt sayfa yalnız verilen bölümleri gösterir ve bildirir', (
    tester,
  ) async {
    AnalysisWindow? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAnalysisFilterSheet(
                context,
                window: AnalysisWindow.last5,
                onWindow: (w) => picked = w,
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    expect(find.text('Aralık'), findsOneWidget);
    expect(find.text('Kaynak'), findsNothing);
    expect(find.text('Alan'), findsNothing);
    await tester.tap(find.text('Son 10'));
    await tester.pumpAndSettle();
    expect(picked, AnalysisWindow.last10);
  });
}
