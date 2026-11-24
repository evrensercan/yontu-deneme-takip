import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../catalog/catalog.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/delta_badge.dart';
import '../../design/tokens.dart';
import '../../domain/compare.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../shared/format.dart';

class ResultSummary extends StatelessWidget {
  const ResultSummary({
    super.key,
    required this.attempt,
    required this.comparison,
    required this.onDone,
  });

  final Attempt attempt;
  final AttemptComparison comparison;

  /// 0: Ana Sayfa, 2: Analiz.
  final ValueChanged<int> onDone;

  @override
  Widget build(BuildContext context) {
    final total = summarizeAttempt(attempt).total;
    final rate = (successRate(total.net, total.questionCount) * 100).round();
    final best = comparison.bestSubject;
    final worst = comparison.worstSubject;
    final rateDelta = comparison.rateDelta;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          color: AppColors.primary,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const Text(
                'Toplam net',
                style: TextStyle(color: AppColors.onDarkMuted),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatNet(total.net),
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${total.correct} doğru · ${total.wrong} yanlış · ${total.blank} boş',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.onDarkMuted),
              ),
              if (attempt.kind == AttemptKind.branch)
                Text(
                  '${getSubjectName(attempt.results.single.subjectId)} · başarı %$rate',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.onDarkMuted),
                ),
              if (comparison.totalDelta != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DeltaBadge(value: comparison.totalDelta),
                ),
              ] else if (rateDelta != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Başarı oranı değişimi: ${formatDelta((rateDelta * 100).roundToDouble())} puan',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.onDarkMuted),
                ),
              ],
            ],
          ),
        ),
        if (best != null || worst != null) ...[
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              spacing: AppSpacing.sm,
              children: [
                if (best != null) _row('En çok yükselen', best),
                if (worst != null) _row('En çok düşen', worst),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Analizi gör',
          icon: Icons.insights_rounded,
          fullWidth: true,
          onPressed: () => onDone(2),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Ana Sayfa',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => onDone(0),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Gelişimini paylaş',
          icon: Icons.ios_share_rounded,
          variant: AppButtonVariant.ghost,
          fullWidth: true,
          onPressed: () => context.push(AppRoutes.share(attempt.id)),
        ),
      ],
    );
  }

  Widget _row(String title, SubjectDelta item) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
            Text(
              getSubjectName(item.subjectId),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      DeltaBadge(value: item.delta),
    ],
  );
}
