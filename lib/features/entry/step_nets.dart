import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/app_card.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import 'attempt_draft_controller.dart';
import 'subject_row.dart';

class StepNets extends StatelessWidget {
  const StepNets({super.key, required this.controller});

  final AttemptDraftController controller;

  @override
  Widget build(BuildContext context) {
    final attempt = controller.attempt;
    final byId = {for (final r in attempt.results) r.subjectId: r};
    final groups = <(String, List<SubjectResult>)>[];
    final used = <String>{};
    for (final test in getExam(attempt.exam).tests) {
      final lines = [
        for (final subject in test.subjects)
          if (byId[subject.id] != null) byId[subject.id]!,
      ];
      if (lines.isEmpty) continue;
      used.addAll(lines.map((l) => l.subjectId));
      groups.add((test.name, lines));
    }
    final others = attempt.results
        .where((r) => !used.contains(r.subjectId))
        .toList();
    if (others.isNotEmpty) groups.add(('Diğer', others));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          for (final (name, lines) in groups)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: [
                  if (lines.length > 1)
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  for (final line in lines)
                    SubjectRow(
                      result: line,
                      onCorrectChanged: (value) => controller.updateResult(
                        line.subjectId,
                        (r) => r.copyWith(correct: value),
                      ),
                      onWrongChanged: (value) => controller.updateResult(
                        line.subjectId,
                        (r) => r.copyWith(wrong: value),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
