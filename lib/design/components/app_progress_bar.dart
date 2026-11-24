import 'package:flutter/material.dart';

import '../tokens.dart';

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    required this.max,
    required this.label,
    this.color = AppColors.primary,
    this.trackColor = AppColors.line,
  });

  final double value;
  final double max;
  final String label;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Semantics(
      label: label,
      value: '%${(ratio * 100).round()}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: trackColor)),
                Container(width: constraints.maxWidth * ratio, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
