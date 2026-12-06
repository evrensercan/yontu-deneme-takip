import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/app_card.dart';
import '../../design/components/app_segmented_control.dart';
import '../../design/components/topic_counter_chip.dart';
import '../../design/tokens.dart';
import '../../domain/error_types.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../domain/validation.dart';
import '../hints/hint_anchor.dart';
import '../hints/hints_controller.dart';
import 'attempt_draft_controller.dart';

enum _MissMode { wrong, blank }

class StepTopics extends StatefulWidget {
  const StepTopics({super.key, required this.controller});

  final AttemptDraftController controller;

  @override
  State<StepTopics> createState() => _StepTopicsState();
}

class _StepTopicsState extends State<StepTopics> {
  _MissMode _mode = _MissMode.wrong;

  int _limit(SubjectResult r) {
    if (_mode == _MissMode.wrong) return r.wrong;
    final blank = calcBlank(r.questionCount, r.correct, r.wrong);
    return blank < 0 ? 0 : blank;
  }

  int _count(TopicMiss m) => _mode == _MissMode.wrong ? m.wrong : m.blank;

  int _used(SubjectResult r) =>
      r.topicMisses.fold(0, (sum, m) => sum + _count(m));

  int _topicCount(SubjectResult r, String topicId) {
    for (final miss in r.topicMisses) {
      if (miss.topicId == topicId) return _count(miss);
    }
    return 0;
  }

  void _change(SubjectResult result, String topicId, int delta) {
    widget.controller.updateResult(result.subjectId, (r) {
      final misses = [...r.topicMisses];
      final index = misses.indexWhere((m) => m.topicId == topicId);
      final old = index >= 0
          ? misses[index]
          : TopicMiss(topicId: topicId, wrong: 0, blank: 0);
      final next = _mode == _MissMode.wrong
          ? old.copyWith(wrong: old.wrong + delta)
          : old.copyWith(blank: old.blank + delta);
      final isEmpty = next.wrong <= 0 && next.blank <= 0;
      if (index >= 0) {
        if (isEmpty) {
          misses.removeAt(index);
        } else {
          misses[index] = next;
        }
      } else if (!isEmpty) {
        misses.add(next);
      }
      return r.copyWith(topicMisses: misses);
    });
  }

  void _changeReason(
    SubjectResult result,
    String topicId,
    ErrorType type,
    int delta,
  ) {
    widget.controller.updateResult(result.subjectId, (r) {
      final misses = [
        for (final m in r.topicMisses)
          if (m.topicId == topicId)
            m.copyWith(
              errorTypes: {
                ...m.errorTypes,
                type: (m.errorTypes[type] ?? 0) + delta,
              },
            )
          else
            m,
      ];
      return r.copyWith(topicMisses: misses);
    });
  }

  @override
  Widget build(BuildContext context) {
    final attempt = widget.controller.attempt;
    final visible = attempt.results
        .where((r) => _limit(r) > 0 || _used(r) > 0)
        .where((r) => getSubject(r.subjectId) != null || _used(r) > 0)
        .toList();
    final over = <String>{
      for (final issue in validateAttempt(attempt))
        if (issue.code == IssueCode.topicWrongOver)
          '${getSubjectName(issue.subjectId)}: işaretli yanlışlar girilen '
              'yanlış sayısını aşıyor'
        else if (issue.code == IssueCode.topicBlankOver)
          '${getSubjectName(issue.subjectId)}: işaretli boşlar boş soru '
              'sayısını aşıyor, Boş sekmesinden azalt'
        // Ders düzeyi taşma kayıtta kırpıldığı için uyarılmaz.
        else if (issue.code == IssueCode.errorTypesOver &&
            issue.topicId != null)
          '${getSubjectName(issue.subjectId)}: '
              '${getTopicName(issue.topicId!)} sebepleri yanlış ve boş '
              'toplamını aşıyor',
    };

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const Text(
          'Bu adım isteğe bağlı. Konuya her dokunuş sayacı 1 artırır.',
          style: TextStyle(color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.md),
        if (over.isNotEmpty) ...[
          AppCard(
            child: Text(
              '${over.join('. ')}. Kaydetmek için sayaçları azalt.',
              style: const TextStyle(
                color: AppColors.down,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppSegmentedControl<_MissMode>(
          label: 'İşaretleme türü',
          options: const [
            SegmentOption(_MissMode.wrong, 'Yanlış'),
            SegmentOption(_MissMode.blank, 'Boş'),
          ],
          value: _mode,
          onChanged: (value) => setState(() => _mode = value),
        ),
        const SizedBox(height: AppSpacing.md),
        if (visible.isEmpty)
          const AppCard(child: Text('Bu türde işaretlenecek soru yok.')),
        for (final result in visible) ...[
          _subjectCard(result),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  Widget _subjectCard(SubjectResult result) {
    final subject = getSubject(result.subjectId);
    final current = subject?.topicGroups ?? const <TopicGroupDef>[];
    final knownIds = {
      for (final group in current)
        for (final topic in group.topics) topic.id,
    };
    // Katalogdan çıkmış konular azaltılabilsin diye ayrı grupta kalır.
    final retired = [
      for (final miss in result.topicMisses)
        if (!knownIds.contains(miss.topicId))
          TopicDef(miss.topicId, getTopicName(miss.topicId)),
    ];
    final groups = [
      ...current,
      if (retired.isNotEmpty) TopicGroupDef('Eski konular', retired),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  getSubjectName(result.subjectId),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${_used(result)} / ${_limit(result)}',
                style: const TextStyle(color: AppColors.inkMuted),
              ),
            ],
          ),
          if (groups.length == 1)
            _chips(result, groups.single)
          else
            for (var i = 0; i < groups.length; i++)
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: PageStorageKey('${result.subjectId}-${groups[i].name}'),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  initiallyExpanded:
                      i == 0 ||
                      groups[i].topics.any(
                        (t) => _topicCount(result, t.id) > 0,
                      ),
                  title: Text(
                    groups[i].name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _chips(result, groups[i]),
                    ),
                  ],
                ),
              ),
          if (result.topicMisses.isNotEmpty) _reasons(result),
        ],
      ),
    );
  }

  Widget _reasons(SubjectResult result) {
    return Column(
      key: ValueKey('${result.subjectId}-reasons'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        const Divider(height: AppSpacing.sm, color: AppColors.line),
        const HintAnchor(
          id: HintId.entryReasons,
          child: Text(
            'Sebepler',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        const Text(
          'İsteğe bağlı: her konunun hatası bilgiden mi, dikkatten mi, '
          'işlemden mi, süreden mi?',
          style: TextStyle(color: AppColors.inkMuted),
        ),
        for (final miss in result.topicMisses) _reasonRow(result, miss),
      ],
    );
  }

  Widget _reasonRow(SubjectResult result, TopicMiss miss) {
    final limit = miss.wrong + miss.blank;
    final used = miss.errorTypeTotal;
    return Column(
      key: ValueKey('${result.subjectId}-${miss.topicId}-reason'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                getTopicName(miss.topicId),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '$used / $limit',
              style: const TextStyle(color: AppColors.inkMuted),
            ),
          ],
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final type in ErrorType.values)
              TopicCounterChip(
                label: errorTypeName(type),
                count: miss.errorTypes[type] ?? 0,
                atLimit: used >= limit,
                onIncrement: () => _changeReason(result, miss.topicId, type, 1),
                onDecrement: () =>
                    _changeReason(result, miss.topicId, type, -1),
              ),
          ],
        ),
      ],
    );
  }

  Widget _chips(SubjectResult result, TopicGroupDef group) {
    final atLimit = _used(result) >= _limit(result);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final topic in group.topics)
          TopicCounterChip(
            label: topic.name,
            count: _topicCount(result, topic.id),
            atLimit: atLimit,
            onIncrement: () => _change(result, topic.id, 1),
            onDecrement: () => _change(result, topic.id, -1),
          ),
      ],
    );
  }
}
