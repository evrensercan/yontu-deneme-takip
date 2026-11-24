import 'package:flutter/material.dart';

import '../../catalog/catalog_types.dart';
import '../../design/components/app_card.dart';
import '../../design/tokens.dart';
import '../../domain/calendar.dart';
import '../../domain/models.dart';
import '../../shared/dates.dart';
import 'attempt_card.dart';

class AttemptCalendar extends StatefulWidget {
  const AttemptCalendar({
    super.key,
    required this.attempts,
    required this.allAttempts,
  });

  final List<Attempt> attempts;
  final List<Attempt> allAttempts;

  @override
  State<AttemptCalendar> createState() => _AttemptCalendarState();
}

class _AttemptCalendarState extends State<AttemptCalendar> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String _selected = toLocalDateString(DateTime.now());

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final grid = buildMonthGrid(_month.year, _month.month, widget.attempts);
    final selected = widget.attempts.where((a) => a.date == _selected).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Önceki ay',
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${monthNameTr(_month.month)} ${_month.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sonraki ay',
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final day in const [
                    'Pt',
                    'Sa',
                    'Ça',
                    'Pe',
                    'Cu',
                    'Ct',
                    'Pa',
                  ])
                    Expanded(
                      child: Text(
                        day,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.82,
                children: [
                  for (final cell in grid)
                    cell == null ? const SizedBox.shrink() : _day(cell),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (selected.isEmpty)
          const Text(
            'Bu günde deneme yok.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.inkMuted),
          ),
        for (final attempt in selected) ...[
          AttemptCard(attempt: attempt, allAttempts: widget.allAttempts),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  String _marker(List<Attempt> attempts) {
    final letters = attempts.map((a) {
      if (a.kind == AttemptKind.branch) return 'B';
      return a.exam == ExamType.tyt ? 'T' : 'A';
    }).toSet();
    return letters.join();
  }

  Widget _day(CalendarCell cell) {
    final isSelected = cell.date == _selected;
    final hasAttempts = cell.attempts.isNotEmpty;
    return InkWell(
      key: ValueKey('day-${cell.date}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _selected = cell.date),
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.ink : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${parseLocalDate(cell.date).day}',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 14,
                fontWeight: hasAttempts ? FontWeight.w800 : FontWeight.w400,
                color: isSelected ? AppColors.surface : AppColors.ink,
              ),
            ),
            if (hasAttempts)
              Text(
                _marker(cell.attempts),
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? AppColors.accent : AppColors.down,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
