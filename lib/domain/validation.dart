import '../catalog/catalog_types.dart';
import 'models.dart';
import 'net.dart';

enum IssueCode {
  negative,
  overLimit,
  topicWrongOver,
  topicBlankOver,
  invalidBranch,
  errorTypesOver,
}

class ValidationIssue {
  const ValidationIssue(this.code, this.subjectId, {this.topicId});

  final IssueCode code;
  final String subjectId;
  final String? topicId;
}

bool _isValidBranch(Attempt attempt) {
  if (attempt.track != null || attempt.results.length != 1) return false;
  final result = attempt.results.single;
  final prefix = attempt.exam == ExamType.tyt ? 'tyt.' : 'ayt.';
  return result.subjectId.startsWith(prefix) &&
      result.questionCount >= 1 &&
      result.questionCount <= maxBranchQuestions;
}

List<ValidationIssue> validateAttempt(Attempt attempt) {
  final issues = <ValidationIssue>[];
  if (attempt.kind == AttemptKind.branch && !_isValidBranch(attempt)) {
    issues.add(
      ValidationIssue(
        IssueCode.invalidBranch,
        attempt.results.isEmpty ? '' : attempt.results.first.subjectId,
      ),
    );
  }
  for (final result in attempt.results) {
    final subjectId = result.subjectId;
    if (result.correct < 0 || result.wrong < 0 || result.questionCount < 0) {
      issues.add(ValidationIssue(IssueCode.negative, subjectId));
    }

    final blank = calcBlank(result.questionCount, result.correct, result.wrong);
    if (blank < 0) {
      issues.add(ValidationIssue(IssueCode.overLimit, subjectId));
    }

    var taggedWrong = 0;
    var taggedBlank = 0;
    for (final miss in result.topicMisses) {
      if (miss.wrong < 0 || miss.blank < 0) {
        issues.add(
          ValidationIssue(IssueCode.negative, subjectId, topicId: miss.topicId),
        );
      }
      // Konu düzeyi sebep kontrolleri
      if (miss.errorTypes.values.any((count) => count < 0)) {
        issues.add(
          ValidationIssue(IssueCode.negative, subjectId, topicId: miss.topicId),
        );
      }
      final missBlank = miss.blank < 0 ? 0 : miss.blank;
      final missWrong = miss.wrong < 0 ? 0 : miss.wrong;
      if (miss.errorTypeTotal > missWrong + missBlank) {
        issues.add(
          ValidationIssue(
            IssueCode.errorTypesOver,
            subjectId,
            topicId: miss.topicId,
          ),
        );
      }
      taggedWrong += miss.wrong;
      taggedBlank += miss.blank;
    }
    if (taggedWrong > result.wrong) {
      issues.add(ValidationIssue(IssueCode.topicWrongOver, subjectId));
    }
    if (taggedBlank > (blank < 0 ? 0 : blank)) {
      issues.add(ValidationIssue(IssueCode.topicBlankOver, subjectId));
    }
    if (result.errorTypes.values.any((count) => count < 0)) {
      issues.add(ValidationIssue(IssueCode.negative, subjectId));
    }
    if (result.errorTypeTotal > result.wrong + (blank < 0 ? 0 : blank)) {
      issues.add(ValidationIssue(IssueCode.errorTypesOver, subjectId));
    }
  }
  return List.unmodifiable(issues);
}
