import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/app_card.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../../domain/error_types.dart';
import '../../domain/models.dart';

/// Konuları fireye göre sıralar; her çubuk sebep renklerine bölünür.
class FireRankingCard extends StatelessWidget {
  const FireRankingCard({
    super.key,
    required this.topics,
    required this.shares,
    required this.scope,
    this.showSubject = true,
  });

  final List<TopicPriority> topics;
  final List<ErrorTypeShare> shares;
  final String scope;
  final bool showSubject;

  static const Map<ErrorType, Color> reasonColors = {
    ErrorType.knowledge: AppColors.primary,
    ErrorType.attention: AppColors.accent,
    ErrorType.calculation: AppColors.down,
    ErrorType.time: AppColors.onDarkMuted,
  };
  static const Color untaggedColor = AppColors.inkMuted;

  static const Map<ErrorType, String> _shortNames = {
    ErrorType.knowledge: 'Bilgi',
    ErrorType.attention: 'Dikkat',
    ErrorType.calculation: 'İşlem',
    ErrorType.time: 'Süre',
  };

  @override
  Widget build(BuildContext context) {
    final maxFire = topics.fold(0, (m, t) => t.total > m ? t.total : m);
    final anyReason = topics.any((t) => t.errorTypes.isNotEmpty);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'En çok fire verdiğin konular',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              Text(
                scope,
                style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
              ),
            ],
          ),
          if (topics.isEmpty)
            const Text(
              'Denemelerde yanlış ve boşlarının konusunu işaretledikçe en çok '
              'fire verdiğin konular burada sıralanır.',
              style: TextStyle(color: AppColors.inkMuted),
            )
          else
            for (var i = 0; i < topics.length; i++)
              _row(i + 1, topics[i], maxFire),
          if (anyReason) _legend(),
          if (shares.isNotEmpty) ...[
            Text(
              [
                for (final s in shares)
                  '${_shortNames[s.type]} %${(s.share * 100).round()}',
              ].join(' · '),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              errorTypeAdvice(shares.first.type),
              style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(int rank, TopicPriority topic, int maxFire) {
    final parts = _parts(topic);
    return Semantics(
      container: true,
      label: '${_semanticLabel(topic, parts)}. ${_subtitle(topic)}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: Text(
                  topic.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${topic.total} fire',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: maxFire == 0 ? 0 : topic.total / maxFire,
              child: _bar(parts),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Text(
              _subtitle(topic),
              style: const TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }

  /// Sebep parçaları (sabit sırada) ve sonda sebepsiz kalan fire.
  List<(Color, int)> _parts(TopicPriority topic) {
    final parts = <(Color, int)>[];
    var left = topic.total;
    for (final type in ErrorType.values) {
      final count = (topic.errorTypes[type] ?? 0).clamp(0, left);
      if (count > 0) parts.add((reasonColors[type]!, count));
      left -= count;
    }
    if (left > 0) parts.add((untaggedColor, left));
    return parts;
  }

  Widget _bar(List<(Color, int)> parts) => SizedBox(
    height: 10,
    child: Row(
      spacing: 2,
      children: [
        for (final (color, count) in parts)
          Expanded(
            flex: count,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    ),
  );

  String _subtitle(TopicPriority topic) {
    final base = showSubject
        ? '${getSubjectName(topic.subjectId)} · ${topic.attemptCount} denemede'
        : '${topic.attemptCount} denemede';
    final type = topic.dominantErrorType;
    return type == null ? base : '$base · çoğu ${_lower(errorTypeName(type))}';
  }

  String _semanticLabel(TopicPriority topic, List<(Color, int)> parts) {
    final pieces = ['${topic.name}, ${topic.total} fire'];
    var tagged = 0;
    for (final type in ErrorType.values) {
      final count = topic.errorTypes[type] ?? 0;
      if (count > 0) {
        pieces.add('${_lower(_shortNames[type]!)} $count');
        tagged += count;
      }
    }
    final untagged = topic.total - tagged;
    if (untagged > 0) pieces.add('sebepsiz $untagged');
    return pieces.join(', ');
  }

  Widget _legend() => Wrap(
    spacing: AppSpacing.md,
    runSpacing: AppSpacing.xs,
    children: [
      for (final type in ErrorType.values)
        _legendItem(reasonColors[type]!, _shortNames[type]!),
      _legendItem(untaggedColor, 'Sebepsiz'),
    ],
  );

  Widget _legendItem(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.xs,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      Text(label, style: const TextStyle(fontSize: 13)),
    ],
  );

  // Dart'ın toLowerCase'i 'İ' harfini noktalı birleşik karaktere çevirir.
  static String _lower(String text) =>
      text.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
}
