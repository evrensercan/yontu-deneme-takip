import 'package:flutter/material.dart';

import '../../design/components/app_card.dart';
import '../../design/components/delta_badge.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../../shared/format.dart';

double roundTwo(double value) => (value * 100).round() / 100;

class SubjectStatCard extends StatelessWidget {
  const SubjectStatCard({super.key, required this.stat});

  final SubjectStat stat;

  @override
  Widget build(BuildContext context) {
    final change = stat.change;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Ort. ${formatNet(roundTwo(stat.avgWrong))} yanlış · ${formatNet(roundTwo(stat.avgBlank))} boş',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${formatNet(roundTwo(stat.avgNet))} / ${stat.questionCount}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              DeltaBadge(value: change == null ? null : roundTwo(change)),
            ],
          ),
        ],
      ),
    );
  }
}
