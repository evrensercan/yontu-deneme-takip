import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_shell.dart';
import '../../catalog/catalog.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/app_progress_bar.dart';
import '../../design/components/confirm_dialog.dart';
import '../../design/components/delta_badge.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/components/exam_tag.dart';
import '../../design/components/net_info.dart';
import '../../design/tokens.dart';
import '../../domain/compare.dart';
import '../../domain/error_types.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import 'attempt_card.dart';

class AttemptDetailPage extends StatefulWidget {
  const AttemptDetailPage({super.key, required this.attemptId});

  final String attemptId;

  @override
  State<AttemptDetailPage> createState() => _AttemptDetailPageState();
}

class _AttemptDetailPageState extends State<AttemptDetailPage> {
  late final Stream<List<Attempt>> _stream = context
      .read<AppRepository>()
      .watchAttempts();

  Future<void> _delete() async {
    final repo = context.read<AppRepository>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Deneme silinsin mi?',
      body: 'Bu işlem geri alınamaz.',
      confirmLabel: 'Sil',
    );
    if (!ok) return;
    try {
      await repo.deleteAttempt(widget.attemptId);
      if (mounted) navigator.pop();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Deneme silinemedi')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Deneme Detayı'),
        actions: [
          IconButton(
            tooltip: 'Paylaş',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => context.push(AppRoutes.share(widget.attemptId)),
          ),
        ],
      ),
      body: StreamBuilder<List<Attempt>>(
        stream: _stream,
        builder: (context, snapshot) {
          final all = snapshot.data;
          if (all == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.ink),
            );
          }
          final matches = all.where((a) => a.id == widget.attemptId);
          if (matches.isEmpty) {
            return const Center(
              child: EmptyStateView(
                icon: Icons.search_off_rounded,
                title: 'Deneme bulunamadı',
                body: 'Bu deneme silinmiş olabilir.',
              ),
            );
          }
          return _content(matches.first, all);
        },
      ),
    );
  }

  Widget _content(Attempt attempt, List<Attempt> all) {
    final summary = summarizeAttempt(attempt);
    final total = summary.total;
    final comparison = compareAttempts(attempt, findPrevious(attempt, all));
    final rate = (successRate(total.net, total.questionCount) * 100).round();
    final misses = [
      for (final result in attempt.results)
        for (final miss in result.topicMisses) (result.subjectId, miss),
    ];
    final errorTypes = buildErrorTypeShares([attempt]);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              Row(
                children: [
                  ExamTag(attempt.exam),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      [
                        formatFullDate(attempt.date),
                        attemptLabel(attempt),
                        ?attempt.publisher,
                      ].join(' · '),
                      style: const TextStyle(color: AppColors.inkMuted),
                    ),
                  ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatNet(total.net),
                            style: const TextStyle(
                              fontSize: 40,
                              height: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text('net · %$rate başarı'),
                        ],
                      ),
                    ),
                  ),
                  const NetInfoButton(),
                  if (comparison.totalDelta != null)
                    DeltaBadge(value: comparison.totalDelta),
                ],
              ),
              if (comparison.totalDelta == null &&
                  comparison.rateDelta != null &&
                  findPrevious(attempt, all) != null)
                Text(
                  'Başarı oranı: ${formatDelta((comparison.rateDelta! * 100).roundToDouble())} puan',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              Row(
                children: [
                  _count('Doğru', total.correct),
                  _count('Yanlış', total.wrong),
                  _count('Boş', total.blank),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _title('Ders netleri'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              for (final line in summary.bySubject) _subjectLine(line),
            ],
          ),
        ),
        if (misses.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _title('Hata yaptığın konular'),
          AppCard(
            child: Column(
              spacing: AppSpacing.sm,
              children: [
                for (final (subjectId, miss) in misses)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              getTopicName(miss.topicId),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              getSubjectName(subjectId),
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        [
                          if (miss.wrong > 0) '${miss.wrong} yanlış',
                          if (miss.blank > 0) '${miss.blank} boş',
                        ].join(' · '),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
        if (errorTypes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _title('Hata türleri'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                for (final share in errorTypes)
                  Text(
                    '${errorTypeName(share.type)} · ${share.count}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: AppButton(
                label: 'Düzenle',
                variant: AppButtonVariant.secondary,
                icon: Icons.edit_outlined,
                fullWidth: true,
                onPressed: () =>
                    openEntryFlow(context, editAttemptId: attempt.id),
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'Sil',
                variant: AppButtonVariant.ghost,
                icon: Icons.delete_outline_rounded,
                fullWidth: true,
                onPressed: _delete,
              ),
            ),
          ],
        ),
      ],
    );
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

  Widget _count(String label, int value) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
        ),
      ],
    ),
  );

  Widget _subjectLine(SubjectLine line) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.xs,
    children: [
      Row(
        children: [
          Expanded(child: Text(line.name)),
          Text(
            '${formatNet(line.net)} / ${line.questionCount}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      AppProgressBar(
        value: line.net < 0 ? 0 : line.net,
        max: line.questionCount.toDouble(),
        label: '${line.name} neti',
        color: AppColors.ink,
      ),
    ],
  );
}
