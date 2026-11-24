import 'models.dart';
import 'net.dart';

class SubjectDelta {
  const SubjectDelta(this.subjectId, this.delta);

  final String subjectId;
  final double delta;
}

class AttemptComparison {
  const AttemptComparison({
    this.totalDelta,
    this.rateDelta,
    this.bestSubject,
    this.worstSubject,
  });

  /// Soru sayıları farklıysa net farkı anlamsız olduğu için null kalır.
  final double? totalDelta;
  final double? rateDelta;
  final SubjectDelta? bestSubject;
  final SubjectDelta? worstSubject;
}

int compareChronologically(Attempt a, Attempt b) {
  final byDate = a.date.compareTo(b.date);
  return byDate != 0 ? byDate : a.createdAt.compareTo(b.createdAt);
}

bool _isSameSeries(Attempt a, Attempt b) {
  if (a.kind != b.kind || a.exam != b.exam) return false;
  if (a.kind == AttemptKind.branch) {
    return a.results.single.subjectId == b.results.single.subjectId;
  }
  return a.track == b.track;
}

Attempt? findPrevious(Attempt current, List<Attempt> attempts) {
  Attempt? previous;
  for (final attempt in attempts) {
    if (attempt.id == current.id || !_isSameSeries(attempt, current)) continue;
    if (compareChronologically(attempt, current) >= 0) continue;
    if (previous == null || compareChronologically(attempt, previous) > 0) {
      previous = attempt;
    }
  }
  return previous;
}

AttemptComparison compareAttempts(Attempt current, Attempt? previous) {
  if (previous == null) return const AttemptComparison();
  final now = summarizeAttempt(current);
  final before = summarizeAttempt(previous);
  final sameSize = now.total.questionCount == before.total.questionCount;

  SubjectDelta? best;
  SubjectDelta? worst;
  if (current.kind == AttemptKind.general) {
    final old = {for (final l in before.bySubject) l.subjectId: l};
    for (final line in now.bySubject) {
      final oldLine = old[line.subjectId];
      if (oldLine == null || oldLine.questionCount != line.questionCount) {
        continue;
      }
      final delta = line.net - oldLine.net;
      if (delta > 0 && (best == null || delta > best.delta)) {
        best = SubjectDelta(line.subjectId, delta);
      }
      if (delta < 0 && (worst == null || delta < worst.delta)) {
        worst = SubjectDelta(line.subjectId, delta);
      }
    }
  }

  return AttemptComparison(
    totalDelta: sameSize ? now.total.net - before.total.net : null,
    rateDelta:
        successRate(now.total.net, now.total.questionCount) -
        successRate(before.total.net, before.total.questionCount),
    bestSubject: best,
    worstSubject: worst,
  );
}
