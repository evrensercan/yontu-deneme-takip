import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_shell.dart';
import '../../catalog/catalog.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/tokens.dart';
import '../../domain/calendar.dart';
import '../../domain/models.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import '../hints/hint_anchor.dart';
import '../hints/hints_controller.dart';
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
            _header(all.isNotEmpty),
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

  Widget _header(bool hasAttempts) => Row(
    children: [
      Expanded(
        child: Text(
          'Denemeler',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      if (hasAttempts)
        IconButton(
          tooltip: _calendar ? 'Liste görünümü' : 'Takvim görünümü',
          icon: Icon(
            _calendar ? Icons.view_list_rounded : Icons.calendar_month_outlined,
          ),
          onPressed: () => setState(() => _calendar = !_calendar),
        ),
    ],
  );

  /// Tümü / TYT genel / AYT genel / Branş tek çip sırasında.
  String get _filterKey => switch ((_exam, _kind)) {
    (null, AttemptKind.branch) => 'brans',
    (ExamType.tyt, _) => 'tyt',
    (ExamType.ayt, _) => 'ayt',
    _ => 'tumu',
  };

  void _setFilter(String key) => setState(() {
    _exam = switch (key) {
      'tyt' => ExamType.tyt,
      'ayt' => ExamType.ayt,
      _ => null,
    };
    _kind = switch (key) {
      'tyt' || 'ayt' => AttemptKind.general,
      'brans' => AttemptKind.branch,
      _ => null,
    };
    if (key != 'brans') _subjectId = null;
  });

  List<Widget> _filters(List<Attempt> all) {
    final branchSubjects = <String>{
      for (final a in all)
        if (a.kind == AttemptKind.branch) a.results.single.subjectId,
    }.toList()..sort((a, b) => compareTr(getSubjectName(a), getSubjectName(b)));
    final selected = _filterKey;
    return [
      // Dört seçenek dar ekranda da tamamen görünsün diye sarılır.
      HintAnchor(
        id: HintId.attemptsFilters,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final (key, label) in const [
              ('tumu', 'Tümü'),
              ('tyt', 'TYT'),
              ('ayt', 'AYT'),
              ('brans', 'Branş'),
            ])
              ChoiceChip(
                key: ValueKey('attempt-chip-$key'),
                label: Text(label),
                selected: selected == key,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: selected == key ? AppColors.primary : AppColors.line,
                ),
                labelStyle: TextStyle(
                  color: selected == key ? AppColors.onPrimary : AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
                shape: const StadiumBorder(),
                onSelected: (_) => _setFilter(key),
              ),
          ],
        ),
      ),
      if (selected == 'brans' && branchSubjects.isNotEmpty) ...[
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
