import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/app_segmented_control.dart';
import '../../design/components/confirm_dialog.dart';
import '../../design/components/net_number_field.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../domain/publishers.dart';
import '../../shared/dates.dart';
import 'attempt_draft_controller.dart';

class StepInfo extends StatefulWidget {
  const StepInfo({super.key, required this.controller});

  final AttemptDraftController controller;

  @override
  State<StepInfo> createState() => _StepInfoState();
}

class _StepInfoState extends State<StepInfo> {
  late final TextEditingController _publisher = TextEditingController(
    text: widget.controller.attempt.publisher ?? '',
  );

  AttemptDraftController get _c => widget.controller;

  @override
  void dispose() {
    _publisher.dispose();
    super.dispose();
  }

  Future<void> _reconfigure({
    AttemptKind? kind,
    ExamType? exam,
    Track? track,
    String? subjectId,
  }) async {
    if (_c.hasEntries) {
      final ok = await showConfirmDialog(
        context,
        title: 'Seçim değişsin mi?',
        body: 'Bu denemeye girdiğin netler ve konu işaretleri silinecek.',
        confirmLabel: 'Değiştir',
      );
      if (!ok || !mounted) return;
    }
    final attempt = _c.attempt;
    final nextKind = kind ?? attempt.kind;
    final nextExam = exam ?? attempt.exam;
    _c.configure(
      kind: nextKind,
      exam: nextExam,
      track: track ?? attempt.track,
      subjectId:
          subjectId ??
          (nextKind == attempt.kind && nextExam == attempt.exam
              ? attempt.results.first.subjectId
              : null),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final current = parseLocalDate(_c.attempt.date);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(now) ? now : current,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null) {
      _c.update((a) => a.copyWith(date: toLocalDateString(picked)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _c.attempt;
    final locked = _c.isEditing;
    final isBranch = attempt.kind == AttemptKind.branch;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (_c.resumed) ...[
          AppCard(
            color: AppColors.primarySoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Yarım kalan denemen açıldı.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                AppButton(
                  label: 'Sil ve baştan başla',
                  variant: AppButtonVariant.ghost,
                  onPressed: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'Yarım deneme silinsin mi?',
                      body: 'Girdiğin değerler geri getirilemez.',
                      confirmLabel: 'Sil',
                    );
                    if (ok) {
                      await _c.discard();
                      _publisher.text = _c.attempt.publisher ?? '';
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!locked) ...[
          AppSegmentedControl<AttemptKind>(
            label: 'Deneme türü',
            options: const [
              SegmentOption(AttemptKind.general, 'Genel'),
              SegmentOption(AttemptKind.branch, 'Branş'),
            ],
            value: attempt.kind,
            onChanged: (value) {
              if (value != attempt.kind) _reconfigure(kind: value);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSegmentedControl<ExamType>(
            label: 'Sınav',
            options: const [
              SegmentOption(ExamType.tyt, 'TYT'),
              SegmentOption(ExamType.ayt, 'AYT'),
            ],
            value: attempt.exam,
            onChanged: (value) {
              if (value != attempt.exam) _reconfigure(exam: value);
            },
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!locked && !isBranch && attempt.exam == ExamType.ayt) ...[
          _label('Bu denemenin alanı'),
          AppSegmentedControl<Track>(
            label: 'Alan',
            options: const [
              SegmentOption(Track.say, 'Sayısal'),
              SegmentOption(Track.ea, 'EA'),
              SegmentOption(Track.soz, 'Sözel'),
            ],
            value: attempt.track ?? _c.profileTrack,
            onChanged: (value) {
              if (value != attempt.track) _reconfigure(track: value);
            },
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (isBranch) ...[
          if (!locked) ...[
            _label('Ders'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final subject in getExam(
                  attempt.exam,
                ).tests.expand((test) => test.subjects))
                  ChoiceChip(
                    label: Text(subject.name),
                    selected: subject.id == attempt.results.single.subjectId,
                    selectedColor: AppColors.primarySoft,
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.line),
                    onSelected: (_) {
                      if (subject.id != attempt.results.single.subjectId) {
                        _reconfigure(subjectId: subject.id);
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppCard(
            child: NetNumberField(
              key: const ValueKey('branch-question-count'),
              label: 'Soru sayısı (1-$maxBranchQuestions)',
              value: attempt.results.single.questionCount,
              max: maxBranchQuestions,
              error: _questionError(attempt.results.single.questionCount),
              onChanged: (value) => _c.updateResult(
                attempt.results.single.subjectId,
                (r) => r.copyWith(questionCount: value),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppCard(
          onTap: _pickDate,
          child: Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 20),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tarih',
                      style: TextStyle(fontSize: 13, color: AppColors.inkMuted),
                    ),
                    Text(
                      formatFullDate(attempt.date),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: TextField(
            controller: _publisher,
            textCapitalization: TextCapitalization.words,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Yayın (isteğe bağlı)',
              border: InputBorder.none,
              counterText: '',
            ),
            onChanged: _setPublisher,
          ),
        ),
        ..._publisherSuggestions(),
      ],
    );
  }

  void _setPublisher(String text) {
    final value = text.trim();
    _c.update((a) => a.copyWith(publisher: value.isEmpty ? null : value));
  }

  /// Daha önce girilen yayınlar; yazılana uyanlar öneri çipi olarak çıkar.
  List<Widget> _publisherSuggestions() {
    final typed = normalizePublisher(_publisher.text);
    final matches = _c.publishers
        .where((name) {
          final key = normalizePublisher(name);
          return key != typed && key.contains(typed);
        })
        .take(5)
        .toList();
    if (matches.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final name in matches)
            ActionChip(
              label: Text(name),
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.line),
              onPressed: () {
                _publisher.text = name;
                _setPublisher(name);
              },
            ),
        ],
      ),
    ];
  }

  String? _questionError(int value) => value < 1 || value > maxBranchQuestions
      ? '1 ile $maxBranchQuestions arasında olmalı'
      : null;

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}
