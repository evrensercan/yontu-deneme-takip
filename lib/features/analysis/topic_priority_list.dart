import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/app_card.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../../domain/error_types.dart';

class TopicPriorityList extends StatelessWidget {
  const TopicPriorityList({super.key, required this.topics});

  final List<TopicPriority> topics;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: topics.isEmpty
          ? const Text('Konu işaretledikçe önceliklerin burada görünür.')
          : Column(
              spacing: AppSpacing.md,
              children: [
                for (var i = 0; i < topics.length; i++) _row(i + 1, topics[i]),
              ],
            ),
    );
  }

  // Baskın sebep varsa alt satıra eklenir.
  String _subtitle(TopicPriority topic) {
    final base =
        '${getSubjectName(topic.subjectId)} · ${topic.attemptCount} denemede';
    final type = topic.dominantErrorType;
    return type == null ? base : '$base · çoğu ${_lower(errorTypeName(type))}';
  }

  // Dart'ın toLowerCase'i 'İ' harfini noktalı birleşik karaktere çevirir.
  String _lower(String text) =>
      text.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  Widget _row(int rank, TopicPriority topic) => Row(
    children: [
      Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.ink,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$rank',
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            color: AppColors.surface,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              topic.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              _subtitle(topic),
              style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Text(
        '${topic.total} hata',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ],
  );
}
