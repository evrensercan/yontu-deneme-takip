import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/app_segmented_control.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';

const Map<Track, String> _trackNames = {
  Track.say: 'Sayısal',
  Track.ea: 'EA',
  Track.soz: 'Sözel',
};

/// Filtre satırında ve fire kartında gösterilen kısa özet.
String analysisFilterSummary({
  required bool subjectView,
  required AnalysisWindow window,
  SubjectSource source = SubjectSource.all,
  Track? aytTrack,
}) {
  final noun = subjectView ? 'sonuç' : 'deneme';
  final base = switch (window) {
    AnalysisWindow.last5 => 'Son 5 $noun',
    AnalysisWindow.last10 => 'Son 10 $noun',
    AnalysisWindow.all => subjectView ? 'Tüm sonuçlar' : 'Tüm denemeler',
  };
  final parts = [base];
  if (subjectView && source == SubjectSource.general) parts.add('Genel');
  if (subjectView && source == SubjectSource.branch) parts.add('Branş');
  if (aytTrack != null) parts.add(_trackNames[aytTrack]!);
  return parts.join(' · ');
}

/// Seyrek kullanılan filtreler; null verilen bölüm gösterilmez.
Future<void> showAnalysisFilterSheet(
  BuildContext context, {
  required AnalysisWindow window,
  required ValueChanged<AnalysisWindow> onWindow,
  SubjectSource? source,
  ValueChanged<SubjectSource>? onSource,
  Track? track,
  ValueChanged<Track>? onTrack,
}) {
  var currentWindow = window;
  var currentSource = source;
  var currentTrack = track;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              _title('Aralık'),
              AppSegmentedControl<AnalysisWindow>(
                label: 'Aralık',
                options: const [
                  SegmentOption(AnalysisWindow.last5, 'Son 5'),
                  SegmentOption(AnalysisWindow.last10, 'Son 10'),
                  SegmentOption(AnalysisWindow.all, 'Tümü'),
                ],
                value: currentWindow,
                onChanged: (value) {
                  setState(() => currentWindow = value);
                  onWindow(value);
                },
              ),
              if (currentSource != null && onSource != null) ...[
                _title('Kaynak'),
                AppSegmentedControl<SubjectSource>(
                  label: 'Kaynak',
                  options: const [
                    SegmentOption(SubjectSource.all, 'Hepsi'),
                    SegmentOption(SubjectSource.general, 'Genel'),
                    SegmentOption(SubjectSource.branch, 'Branş'),
                  ],
                  value: currentSource!,
                  onChanged: (value) {
                    setState(() => currentSource = value);
                    onSource(value);
                  },
                ),
              ],
              if (currentTrack != null && onTrack != null) ...[
                _title('Alan'),
                AppSegmentedControl<Track>(
                  label: 'Alan',
                  options: const [
                    SegmentOption(Track.say, 'Sayısal'),
                    SegmentOption(Track.ea, 'EA'),
                    SegmentOption(Track.soz, 'Sözel'),
                  ],
                  value: currentTrack!,
                  onChanged: (value) {
                    setState(() => currentTrack = value);
                    onTrack(value);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _title(String text) => Padding(
  padding: const EdgeInsets.only(top: AppSpacing.sm),
  child: Text(
    text,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
  ),
);
