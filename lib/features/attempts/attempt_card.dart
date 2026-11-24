import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../catalog/catalog.dart';
import '../../design/components/app_card.dart';
import '../../design/components/delta_badge.dart';
import '../../design/components/exam_tag.dart';
import '../../design/tokens.dart';
import '../../domain/compare.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';

const Map<Track, String> trackNames = {
  Track.say: 'Sayısal',
  Track.ea: 'Eşit Ağırlık',
  Track.soz: 'Sözel',
};

/// Kartlarda denemenin türünü anlatan kısa metin.
String attemptLabel(Attempt attempt) {
  if (attempt.kind == AttemptKind.branch) {
    return 'Branş · ${getSubjectName(attempt.results.single.subjectId)}';
  }
  final track = attempt.track;
  return track == null ? 'Genel' : 'Genel · ${trackNames[track]}';
}

class AttemptCard extends StatelessWidget {
  const AttemptCard({
    super.key,
    required this.attempt,
    required this.allAttempts,
  });

  final Attempt attempt;
  final List<Attempt> allAttempts;

  @override
  Widget build(BuildContext context) {
    final total = summarizeAttempt(attempt).total;
    final comparison = compareAttempts(
      attempt,
      findPrevious(attempt, allAttempts),
    );
    final publisher = attempt.publisher;
    final subtitle = publisher == null
        ? attemptLabel(attempt)
        : '${attemptLabel(attempt)} · $publisher';
    final isBranch = attempt.kind == AttemptKind.branch;

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: () => context.push(AppRoutes.attemptDetail(attempt.id)),
      child: Row(
        children: [
          ExamTag(attempt.exam),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDayMonth(attempt.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.inkMuted,
                    fontSize: 14,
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
                isBranch
                    ? '${formatNet(total.net)} / ${total.questionCount}'
                    : formatNet(total.net),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (comparison.totalDelta != null || !isBranch)
                DeltaBadge(value: comparison.totalDelta)
              else
                Text(
                  '%${(successRate(total.net, total.questionCount) * 100).round()}',
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
