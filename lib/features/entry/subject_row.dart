import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/net_number_field.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../shared/format.dart';

class SubjectRow extends StatelessWidget {
  const SubjectRow({
    super.key,
    required this.result,
    required this.onCorrectChanged,
    required this.onWrongChanged,
  });

  final SubjectResult result;
  final ValueChanged<int> onCorrectChanged;
  final ValueChanged<int> onWrongChanged;

  @override
  Widget build(BuildContext context) {
    final subject = getSubject(result.subjectId);
    final blank = calcBlank(result.questionCount, result.correct, result.wrong);
    final error = blank < 0 ? 'Toplam en fazla ${result.questionCount}' : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          subject?.entryLabel ?? getSubjectName(result.subjectId),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: NetNumberField(
                key: ValueKey('${result.subjectId}-correct'),
                label: 'Doğru',
                value: result.correct,
                max: result.questionCount,
                onChanged: onCorrectChanged,
              ),
            ),
            Expanded(
              child: NetNumberField(
                key: ValueKey('${result.subjectId}-wrong'),
                label: 'Yanlış',
                value: result.wrong,
                max: result.questionCount,
                error: error,
                onChanged: onWrongChanged,
              ),
            ),
            SizedBox(
              width: 72,
              child: Column(
                children: [
                  const Text(
                    'Net',
                    style: TextStyle(fontSize: 13, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatNet(calcNet(result.correct, result.wrong)),
                      key: ValueKey('${result.subjectId}-net'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${blank < 0 ? 0 : blank} boş',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
