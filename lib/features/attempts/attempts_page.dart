import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_shell.dart';
import '../../catalog/catalog.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/app_segmented_control.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/tokens.dart';
import '../../domain/calendar.dart';
import '../../domain/models.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import 'attempt_calendar.dart';
import 'attempt_card.dart';

class AttemptsPage extends StatefulWidget {
  const AttemptsPage({super.key});

  @override
  State<AttemptsPage> createState() => _AttemptsPageState();
}

class _AttemptsPageState extends State<AttemptsPage> {
  late final Stream<List<Attempt>> _stream = context
      .read<AppRepository>()
      .watchAttempts();
  bool _calendar = false;
  ExamType? _exam;
  AttemptKind? _kind;
  String? _subjectId;

  List<Attempt> _filter(List<Attempt> attempts) => attempts.where((a) {
    if (_exam != null && a.exam != _exam) return false;
    if (_kind != null && a.kind != _kind) return false;
    if (_kind == AttemptKind.branch &&
        _subjectId != null &&
        a.results.single.subjectId != _subjectId) {
      return false;
    }
    return true;
  }).toList();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Attempt>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Denemeler açılamadı',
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
        final subjectId = _subjectId;
        if (subjectId != null &&
            !all.any(
              (a) =>
                  a.kind == AttemptKind.branch &&
                  a.results.single.subjectId == subjectId,
            )) {
          _subjectId = null;
        }
        final filtered = _filter(all);
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Denemeler',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.md),
            if (all.isEmpty)
              AppCard(
                child: EmptyStateView(
                  icon: Icons.note_add_outlined,
                  title: 'Henüz deneme yok',
                  body: 'İlk denemeni ekleyince burada görünecek.',
                  action: AppButton(
                    label: 'Deneme ekle',
                    icon: Icons.add_rounded,
                    onPressed: () => openEntryFlow(context),
                  ),
                ),
              )
            else ...[
              ..._filters(all),
              const SizedBox(height: AppSpacing.lg),
              if (_calendar)
                AttemptCalendar(attempts: filtered, allAttempts: all)
              else if (filtered.isEmpty)
                const AppCard(child: Text('Bu filtreye uyan deneme yok.'))
              else
                ..._list(filtered, all),
            ],
          ],
        );
      },
    );
  }

  List<Widget> _filters(List<Attempt> all) {
    final branchSubjects = <String>{
      for (final a in all)
        if (a.kind == AttemptKind.branch && (_exam == null || a.exam == _exam))
          a.results.single.subjectId,
    }.toList()..sort((a, b) => compareTr(getSubjectName(a), getSubjectName(b)));
    return [
      AppSegmentedControl<bool>(
        label: 'Görünüm',
        options: const [
          SegmentOption(false, 'Liste'),
          SegmentOption(true, 'Takvim'),
        ],
        value: _calendar,
        onChanged: (value) => setState(() => _calendar = value),
      ),
      const SizedBox(height: AppSpacing.sm),
      AppSegmentedControl<ExamType?>(
        label: 'Sınav filtresi',
        options: const [
          SegmentOption(null, 'Tümü'),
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
      AppSegmentedControl<AttemptKind?>(
        label: 'Tür filtresi',
        options: const [
          SegmentOption(null, 'Hepsi'),
          SegmentOption(AttemptKind.general, 'Genel'),
          SegmentOption(AttemptKind.branch, 'Branş'),
        ],
        value: _kind,
        onChanged: (value) => setState(() {
          _kind = value;
          _subjectId = null;
        }),
      ),
      if (_kind == AttemptKind.branch && branchSubjects.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final id in branchSubjects)
              ChoiceChip(
                label: Text(getSubjectName(id)),
                selected: _subjectId == id,
                selectedColor: AppColors.primarySoft,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.line),
                onSelected: (selected) =>
                    setState(() => _subjectId = selected ? id : null),
              ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _list(List<Attempt> filtered, List<Attempt> all) => [
    for (final group in groupAttemptsByMonth(filtered)) ...[
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Text(
          '${monthNameTr(int.parse(group.monthKey.substring(5)))} ${group.monthKey.substring(0, 4)}',
          style: const TextStyle(
            color: AppColors.inkMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      for (final attempt in group.attempts) ...[
        AttemptCard(attempt: attempt, allAttempts: all),
        const SizedBox(height: AppSpacing.sm),
      ],
    ],
  ];
}
