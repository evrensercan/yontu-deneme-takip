import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_shell.dart';
import '../../app/profile_controller.dart';
import '../../catalog/catalog.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/app_progress_bar.dart';
import '../../design/components/app_segmented_control.dart';
import '../../design/components/delta_badge.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../../domain/error_types.dart';
import '../../domain/models.dart';
import '../../domain/publishers.dart';
import '../../shared/format.dart';
import 'net_trend_chart.dart';
import 'subject_stat_card.dart' show SubjectStatCard, roundTwo;
import 'topic_priority_list.dart';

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
  bool _subjectView = false;
  AnalysisWindow _window = AnalysisWindow.last5;
  Track? _track;
  Track? _profileTrackSeen;
  String? _subjectId;
  SubjectSource _source = SubjectSource.all;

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
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Analiz',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.md),
            if (all.isEmpty)
              _empty('Analiz için deneme ekle', withAction: true)
            else ...[
              ..._filters(track),
              const SizedBox(height: AppSpacing.md),
              ...(_subjectView
                  ? _subjectContent(all)
                  : _generalContent(all, track)),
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

  List<Widget> _filters(Track track) => [
    AppSegmentedControl<ExamType>(
      label: 'Sınav',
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
    const SizedBox(height: AppSpacing.sm),
    AppSegmentedControl<bool>(
      label: 'Görünüm',
      options: const [
        SegmentOption(false, 'Genel'),
        SegmentOption(true, 'Ders'),
      ],
      value: _subjectView,
      onChanged: (value) => setState(() => _subjectView = value),
    ),
    const SizedBox(height: AppSpacing.sm),
    AppSegmentedControl<AnalysisWindow>(
      label: 'Aralık',
      options: const [
        SegmentOption(AnalysisWindow.last5, 'Son 5'),
        SegmentOption(AnalysisWindow.last10, 'Son 10'),
        SegmentOption(AnalysisWindow.all, 'Tümü'),
      ],
      value: _window,
      onChanged: (value) => setState(() => _window = value),
    ),
    if (!_subjectView && _exam == ExamType.ayt) ...[
      const SizedBox(height: AppSpacing.sm),
      AppSegmentedControl<Track>(
        label: 'Alan',
        options: const [
          SegmentOption(Track.say, 'Sayısal'),
          SegmentOption(Track.ea, 'EA'),
          SegmentOption(Track.soz, 'Sözel'),
        ],
        value: track,
        onChanged: (value) => setState(() => _track = value),
      ),
    ],
  ];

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
      const SizedBox(height: AppSpacing.lg),
      _title('Ders performansı'),
      for (final stat in stats) ...[
        SubjectStatCard(stat: stat),
        const SizedBox(height: AppSpacing.sm),
      ],
      const SizedBox(height: AppSpacing.md),
      _title('Öncelikli konular'),
      TopicPriorityList(topics: rankTopicPriorities(attempts)),
      ..._errorTypeSection(buildErrorTypeShares(attempts)),
      ..._publisherSection(all, track),
    ];
  }

  List<Widget> _errorTypeSection(List<ErrorTypeShare> shares) {
    if (shares.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpacing.lg),
      _title('Hata türleri'),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            for (final share in shares) ...[
              Text(
                '${errorTypeName(share.type)} · %${(share.share * 100).round()}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              AppProgressBar(
                value: share.share,
                max: 1,
                label: '${errorTypeName(share.type)} payı',
                color: AppColors.ink,
              ),
            ],
            Text(
              errorTypeAdvice(shares.first.type),
              style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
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

  List<Widget> _subjectContent(List<Attempt> all) {
    final subjects = getExam(
      _exam,
    ).tests.expand((test) => test.subjects).toList();
    final subjectId = subjects.any((s) => s.id == _subjectId)
        ? _subjectId!
        : subjects.first.id;
    final entries = selectSubjectEntries(
      attempts: all,
      subjectId: subjectId,
      source: _source,
      window: _window,
    );
    return [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final subject in subjects)
            ChoiceChip(
              label: Text(subject.name),
              selected: subject.id == subjectId,
              selectedColor: AppColors.primarySoft,
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.line),
              onSelected: (_) => setState(() => _subjectId = subject.id),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      AppSegmentedControl<SubjectSource>(
        label: 'Kaynak',
        options: const [
          SegmentOption(SubjectSource.all, 'Hepsi'),
          SegmentOption(SubjectSource.general, 'Genel'),
          SegmentOption(SubjectSource.branch, 'Branş'),
        ],
        value: _source,
        onChanged: (value) => setState(() => _source = value),
      ),
      const SizedBox(height: AppSpacing.md),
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
      const SizedBox(height: AppSpacing.lg),
      _title('Öncelikli konular'),
      TopicPriorityList(topics: rankSubjectTopics(attempts, subjectId)),
      ..._errorTypeSection(
        buildErrorTypeShares(attempts, subjectId: subjectId),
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
