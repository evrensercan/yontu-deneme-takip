import 'package:flutter/material.dart';

import '../../catalog/catalog_types.dart';
import '../tokens.dart';

class ExamTag extends StatelessWidget {
  const ExamTag(this.exam, {super.key});

  final ExamType exam;

  @override
  Widget build(BuildContext context) {
    final isTyt = exam == ExamType.tyt;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isTyt ? AppColors.ink : AppColors.accent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isTyt ? 'TYT' : 'AYT',
        style: TextStyle(
          color: isTyt ? AppColors.surface : AppColors.onAccent,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
