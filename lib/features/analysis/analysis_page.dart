import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_shell.dart';
import '../../app/profile_controller.dart';
import '../../catalog/catalog.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/app_segmented_control.dart';
import '../../design/components/delta_badge.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../../domain/error_types.dart';
import '../../domain/models.dart';
import '../../domain/publishers.dart';
import '../../shared/format.dart';
import '../hints/hint_anchor.dart';
import '../hints/hints_controller.dart';
import 'analysis_filters.dart';
import 'fire_ranking_card.dart';
import 'net_trend_chart.dart';
import 'subject_stat_card.dart' show SubjectStatCard, roundTwo;

class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key});

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  late final Stream<List<Attempt>> _stream = context
      .read<AppRepository>()
      .watchAttempts();
  ExamType _exam = ExamType.tyt;
  AnalysisWindow _window = AnalysisWindow.last5;
  Track? _track;
  Track? _profileTrackSeen;

  /// null = Genel görünüm; dolu = o dersin görünümü.
  String? _subjectId;
  SubjectSource _source = SubjectSource.all;

  List<SubjectDef> get _subjects =>
      getExam(_exam).tests.expand((test) => test.subjects).toList();

  @override
  Widget build(BuildContext context) {
    final profileTrack = context.select<ProfileController, Track>(
      (c) => c.profile?.track ?? Track.say,
    );
    return StreamBuilder<List<Attempt>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Analiz açılamadı',
              body: 'Uygulamayı kapatıp yeniden açmayı dene.',
            ),
          );
        }
        final all = snapshot.data;
        if (all == null) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.ink),
          );
        }
        // Profil alanı değişirse elle seçilen alan bırakılır.
        if (_profileTrackSeen != profileTrack) {
          _profileTrackSeen = profileTrack;
          _track = null;
        }
        final track = _track ?? profileTrack;
        // Seçili ders bu sınavda yoksa Genel'e dönülür.
        final subjectId = _subjects.any((s) => s.id == _subjectId)
            ? _subjectId
            : null;
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _header(),
            const SizedBox(height: AppSpacing.sm),
            if (all.isEmpty)
              _empty('Analiz için deneme ekle', withAction: true)
            else ...[
              HintAnchor(id: HintId.analysisChips, child: _chips(subjectId)),
              _filterRow(subjectId, track),
              const SizedBox(height: AppSpacing.sm),
              ...(subjectId == null
                  ? _generalContent(all, track)
                  : _subjectContent(all, subjectId)),
            ],
          ],
        );
      },
    );
  }

  Widget _empty(String title, {bool withAction = false}) => AppCard(
    child: EmptyStateView(
      icon: Icons.insights_outlined,
      title: title,
      body: withAction
          ? 'İlk denemenden sonra gelişimin burada görünecek.'
          : 'Bu seçime uyan deneme yok.',
      action: withAction
          ? AppButton(
              label: 'Deneme ekle',
              icon: Icons.add_rounded,
              onPressed: () => openEntryFlow(context),
            )
          : null,
    ),
  );

  Widget _header() => Row(
    children: [
      Expanded(
        child: Text(
          'Analiz',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      AppSegmentedControl<ExamType>(
        label: 'Sınav',
        expand: false,
        options: const [
          SegmentOption(ExamType.tyt, 'TYT'),
          SegmentOption(ExamType.ayt, 'AYT'),
        ],
        value: _exam,
        onChanged: (value) => setState(() {
          _exam = value;
          _subjectId = null;
        }),
      ),
    ],
  );

  // Çip sayısı az; hepsi kurulur ki ekran dışındakiler de erişilebilir olsun.
  Widget _chips(String? subjectId) => SingleChildScrollView(
    key: const ValueKey('analysis-chips'),
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        _chip('genel', 'Genel', subjectId == null, null),
        for (final subject in _subjects)
          _chip(subject.id, subject.name, subject.id == subjectId, subject.id),
      ],
    ),
  );

  Widget _chip(String key, String label, bool selected, String? value) =>
      Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: ChoiceChip(
          key: ValueKey('chip-$key'),
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.surface,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.line,
          ),
          labelStyle: TextStyle(
            color: selected ? AppColors.onPrimary : AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
          shape: const StadiumBorder(),
          onSelected: (_) => setState(() => _subjectId = value),
        ),
      );

  String _summary(String? subjectId, Track track) => analysisFilterSummary(
    subjectView: subjectId != null,
    window: _window,
    source: _source,
    aytTrack: subjectId == null && _exam == ExamType.ayt ? track : null,
  );

  Widget _filterRow(String? subjectId, Track track) => Row(
    children: [
      Expanded(
        child: Text(
          _summary(subjectId, track),
          style: const TextStyle(color: AppColors.inkMuted),
        ),
      ),
      IconButton(
        tooltip: 'Filtrele',
        icon: const Icon(Icons.tune_rounded),
        onPressed: () => showAnalysisFilterSheet(
          context,
          window: _window,
          onWindow: (value) => setState(() => _window = value),
          source: subjectId != null ? _source : null,
          onSource: subjectId != null
              ? (value) => setState(() => _source = value)
              : null,
          track: subjectId == null && _exam == ExamType.ayt ? track : null,
          onTrack: subjectId == null && _exam == ExamType.ayt
              ? (value) => setState(() => _track = value)
              : null,
        ),
      ),
    ],
  );

  List<Widget> _generalContent(List<Attempt> all, Track track) {
    final attempts = selectAttempts(
      attempts: all,
      exam: _exam,
      track: _exam == ExamType.ayt ? track : null,
      window: _window,
    );
    if (attempts.isEmpty) return [_empty('Genel deneme yok')];
    final stats = buildSubjectStats(attempts);
    final insight = buildInsight(stats, attempts.length);
    final target = context.read<ProfileController>().profile?.targets[_exam];
    final trend = buildNetTrend(attempts);
    return [
      _insightCard(insight),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            const Text(
              'Net gelişimi',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            NetTrendChart(
              key: ValueKey('general-$_exam-$track-$_window-${trend.length}'),
              points: [for (final p in trend) ChartPoint(p.date, p.net)],
              target: target,
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      FireRankingCard(
        topics: rankTopicsByFire(attempts),
        shares: buildErrorTypeShares(attempts),
        scope: _summary(null, track),
      ),
      const SizedBox(height: AppSpacing.lg),
      _title('Ders performansı'),
      for (final stat in stats) ...[
        SubjectStatCard(stat: stat),
        const SizedBox(height: AppSpacing.sm),
      ],
      ..._publisherSection(all, track),
    ];
  }

  /// Aralık filtresinden bağımsız: seçili sınav ve alanın tüm genel denemeleri.
  List<Widget> _publisherSection(List<Attempt> all, Track track) {
    final stats = buildPublisherStats(
      selectAttempts(
        attempts: all,
        exam: _exam,
        track: _exam == ExamType.ayt ? track : null,
        window: AnalysisWindow.all,
      ).reversed.toList(),
    );
    if (stats.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpacing.lg),
      _title('Yayınlar'),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            for (final stat in stats)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stat.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${stat.count} deneme · ort. ${formatNet(roundTwo(stat.avgNet))} net',
                  ),
                ],
              ),
            const Text(
              'Yayınların zorluğu farklıdır, düşük net her zaman geriledin '
              'demek değil.',
              style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _insightCard(String? insight) => AppCard(
    color: AppColors.primarySoft,
    child: Row(
      children: [
        const Icon(Icons.lightbulb_outline_rounded),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            insight ?? 'Eğilim için en az 3 deneme gerekir.',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  List<Widget> _subjectContent(List<Attempt> all, String subjectId) {
    final entries = selectSubjectEntries(
      attempts: all,
      subjectId: subjectId,
      source: _source,
      window: _window,
    );
    return [
      if (entries.isEmpty)
        _empty('${getSubjectName(subjectId)} sonucu yok')
      else
        ..._subjectResults(subjectId, entries),
    ];
  }

  List<Widget> _subjectResults(String subjectId, List<SubjectEntry> entries) {
    final analysis = buildSubjectAnalysis(entries);
    final change = analysis.rateChange;
    final attempts = [for (final e in entries) e.attempt];
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    getSubjectName(subjectId),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (change != null) DeltaBadge(value: roundTwo(change * 100)),
              ],
            ),
            Text(
              'Ort. başarı %${formatNet(roundTwo(analysis.avgRate * 100))} · ${entries.length} sonuç',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              'Ort. ${formatNet(roundTwo(analysis.avgNet))} net · ${formatNet(roundTwo(analysis.avgWrong))} yanlış · ${formatNet(roundTwo(analysis.avgBlank))} boş',
              style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
            if (change == null)
              const Text(
                'Eğilim için en az 3 sonuç gerekir.',
                style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            const Text(
              'Başarı oranı',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            NetTrendChart(
              key: ValueKey(
                'subject-$subjectId-$_source-$_window-${entries.length}',
              ),
              points: [
                for (final e in entries) ChartPoint(e.date, e.rate * 100),
              ],
              unit: 'başarı',
              prefix: '%',
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      FireRankingCard(
        topics: rankTopicsByFire(attempts, subjectId: subjectId),
        shares: buildErrorTypeShares(attempts, subjectId: subjectId),
        scope: analysisFilterSummary(
          subjectView: true,
          window: _window,
          source: _source,
        ),
        showSubject: false,
      ),
    ];
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}
