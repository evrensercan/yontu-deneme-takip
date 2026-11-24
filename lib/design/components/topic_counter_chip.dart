import 'package:flutter/material.dart';

import '../tokens.dart';

class TopicCounterChip extends StatelessWidget {
  const TopicCounterChip({
    super.key,
    required this.label,
    required this.count,
    required this.atLimit,
    required this.onIncrement,
    required this.onDecrement,
  });

  final String label;
  final int count;
  final bool atLimit;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final active = count > 0;
    final textColor = !active && atLimit ? AppColors.inkMuted : AppColors.ink;
    final radius = BorderRadius.circular(AppRadius.control);

    return Material(
      color: active ? AppColors.primarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: active ? AppColors.primary : AppColors.line,
          width: active ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active)
              Tooltip(
                message: '$label azalt',
                child: InkWell(
                  onTap: onDecrement,
                  child: const SizedBox(
                    width: 40,
                    height: AppSizes.minTouch,
                    child: Icon(
                      Icons.remove_rounded,
                      size: 18,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            Flexible(
              child: Semantics(
                button: true,
                enabled: !atLimit,
                label: '$label, $count işaretli',
                excludeSemantics: true,
                child: InkWell(
                  onTap: atLimit ? null : onIncrement,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.minTouch,
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: active ? AppSpacing.xs : AppSpacing.md,
                        right: AppSpacing.md,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 15,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (active) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              constraints: const BoxConstraints(minWidth: 24),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.ink,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$count',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.surface,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
