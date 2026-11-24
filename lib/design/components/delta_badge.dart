import 'package:flutter/material.dart';

import '../../shared/format.dart';
import '../tokens.dart';

class DeltaBadge extends StatelessWidget {
  const DeltaBadge({super.key, required this.value});

  final double? value;

  @override
  Widget build(BuildContext context) {
    final current = value;
    final isUp = current != null && current > 0;
    final isDown = current != null && current < 0;
    final color = isUp
        ? AppColors.up
        : isDown
        ? AppColors.down
        : AppColors.inkMuted;
    final description = isUp
        ? 'artış'
        : isDown
        ? 'düşüş'
        : 'değişim yok';

    return Semantics(
      label: '$description ${formatDelta(current)} net',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isUp) Icon(Icons.arrow_upward_rounded, size: 16, color: color),
          if (isDown)
            Icon(Icons.arrow_downward_rounded, size: 16, color: color),
          if (isUp || isDown) const SizedBox(width: 2),
          Text(
            formatDelta(current),
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
