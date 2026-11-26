import 'dart:math' as math;

import '../catalog/catalog.dart';
import '../shared/format.dart';
import 'compare.dart';
import 'models.dart';
import 'net.dart';

enum AnalysisWindow { last5, last10, all }

enum SubjectSource { all, general, branch }

const double _topicDecay = 0.8;
const double _insightThreshold = 0.5;
const int minTrendAttempts = 3;

class NetTrendPoint {
  const NetTrendPoint(this.attemptId, this.date, this.net);

  final String attemptId;
  final String date;
  final double net;
}

class SubjectStat {
  const SubjectStat({
    required this.subjectId,
    required this.name,
    required this.questionCount,
    required this.avgNet,
    required this.avgWrong,
    required this.avgBlank,
    required this.change,
  });

  final String subjectId;
  final String name;
  final int questionCount;
  final double avgNet;
  final double avgWrong;
  final double avgBlank;
  final double? change;
}

class TopicPriority {
  const TopicPriority({
    required this.topicId,
    required this.name,
    required this.subjectId,
    required this.wrong,
    required this.blank,
    required this.attemptCount,
    required this.score,
    this.errorTypes = const {},
  });

  final String topicId;
  final String name;
  final String subjectId;
  final int wrong;
  final int blank;
  final int attemptCount;
  final double score;
  final Map<ErrorType, int> errorTypes;

  int get total => wrong + blank;

  /// Yalnızca hataların çoğunluğunu (kesin >%50) açıklayan sebep; yoksa null.
  ErrorType? get dominantErrorType {
    ErrorType? best;
    var bestCount = 0;
    for (final type in ErrorType.values) {
      final count = errorTypes[type] ?? 0;
      if (count > bestCount) {
        best = type;
        bestCount = count;
      }
    }
    if (best == null || bestCount * 2 <= total) return null;
    return best;
  }
}

class SubjectEntry {
  const SubjectEntry({
    required this.attempt,
    required this.line,
    required this.rate,
  });

  final Attempt attempt;
  final NetLine line;
  final double rate;

  String get attemptId => attempt.id;
  String get date => attempt.date;
  AttemptKind get kind => attempt.kind;
}

class SubjectAnalysis {
  const SubjectAnalysis({
    required this.avgNet,
    required this.avgRate,
    required this.avgWrong,
    required this.avgBlank,
    required this.rateChange,
  });

  final double avgNet;
  final double avgRate;
  final double avgWrong;
  final double avgBlank;
  final double? rateChange;
}

List<T> _applyWindow<T>(List<T> items, AnalysisWindow window) {
  final limit = switch (window) {
    AnalysisWindow.last5 => 5,
    AnalysisWindow.last10 => 10,
    AnalysisWindow.all => items.length,
  };
  return items.length <= limit ? items : items.sublist(items.length - limit);
}

double _average(Iterable<num> values) {
  if (values.isEmpty) return 0;
  return values.fold<double>(0, (sum, v) => sum + v) / values.length;
}

/// Son yarının ortalaması − ilk yarının ortalaması.
double? _change(List<double> values) {
  if (values.length < minTrendAttempts) return null;
  final split = values.length ~/ 2;
  return _average(values.skip(split)) - _average(values.take(split));
}

List<Attempt> selectAttempts({
  required List<Attempt> attempts,
  required ExamType exam,
  Track? track,
  required AnalysisWindow window,
}) {
  final selected =
      attempts
          .where(
            (a) =>
                a.kind == AttemptKind.general &&
                a.exam == exam &&
                (exam == ExamType.tyt || a.track == track),
          )
          .toList()
        ..sort(compareChronologically);
  return _applyWindow(selected, window);
}

List<NetTrendPoint> buildNetTrend(List<Attempt> attempts) => [
  for (final attempt in attempts)
    NetTrendPoint(
      attempt.id,
      attempt.date,
      summarizeAttempt(attempt).total.net,
    ),
];

/// Kılavuz soru sayısını değiştirirse eski neti güncel ölçeğe taşır.
double _scaledNet(NetLine line, int questionCount) =>
    line.questionCount == questionCount
    ? line.net
    : successRate(line.net, line.questionCount) * questionCount;

List<SubjectStat> buildSubjectStats(List<Attempt> attempts) {
  final lines = <String, List<SubjectLine>>{};
  for (final attempt in attempts) {
    for (final line in summarizeAttempt(attempt).bySubject) {
      lines.putIfAbsent(line.subjectId, () => []).add(line);
    }
  }
  return [
    for (final entry in lines.entries)
      SubjectStat(
        subjectId: entry.key,
        name: entry.value.first.name,
        questionCount: entry.value.last.questionCount,
        avgNet: _average(
          entry.value.map((l) => _scaledNet(l, entry.value.last.questionCount)),
        ),
        avgWrong: _average(entry.value.map((l) => l.wrong)),
        avgBlank: _average(entry.value.map((l) => l.blank)),
        change: _change([
          for (final l in entry.value)
            _scaledNet(l, entry.value.last.questionCount),
        ]),
      ),
  ];
}

List<TopicPriority> rankTopicPriorities(
  List<Attempt> attempts, {
  int limit = 5,
}) => _rankTopics(attempts, null, limit);

List<TopicPriority> rankSubjectTopics(
  List<Attempt> attempts,
  String subjectId, {
  int limit = 5,
}) => _rankTopics(attempts, subjectId, limit);

/// Aralıktaki toplam fireye (yanlış + boş) göre; yakınlık ağırlığı yok.
List<TopicPriority> rankTopicsByFire(
  List<Attempt> attempts, {
  String? subjectId,
  int limit = 5,
}) {
  final ranked = _collectTopics(attempts, subjectId)
    ..sort((a, b) {
      final byTotal = b.total.compareTo(a.total);
      if (byTotal != 0) return byTotal;
      final byCount = b.attemptCount.compareTo(a.attemptCount);
      return byCount != 0 ? byCount : compareTr(a.name, b.name);
    });
  return ranked.take(limit).toList();
}

List<TopicPriority> _rankTopics(
  List<Attempt> attempts,
  String? subjectId,
  int limit,
) {
  final ranked = _collectTopics(attempts, subjectId)
    ..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byCount = b.attemptCount.compareTo(a.attemptCount);
      return byCount != 0 ? byCount : compareTr(a.name, b.name);
    });
  return ranked.take(limit).toList();
}

List<TopicPriority> _collectTopics(List<Attempt> attempts, String? subjectId) {
  final newestFirst = [...attempts]
    ..sort((a, b) => compareChronologically(b, a));
  final items = <String, TopicPriority>{};
  for (var i = 0; i < newestFirst.length; i++) {
    final weight = math.pow(_topicDecay, i).toDouble();
    for (final result in newestFirst[i].results) {
      if (subjectId != null && result.subjectId != subjectId) continue;
      for (final miss in result.topicMisses) {
        final old = items[miss.topicId];
        items[miss.topicId] = TopicPriority(
          topicId: miss.topicId,
          name: getTopicName(miss.topicId),
          subjectId: result.subjectId,
          wrong: (old?.wrong ?? 0) + miss.wrong,
          blank: (old?.blank ?? 0) + miss.blank,
          attemptCount: (old?.attemptCount ?? 0) + 1,
          score: (old?.score ?? 0) + (miss.wrong + miss.blank) * weight,
          errorTypes: {
            for (final type in ErrorType.values)
              if (((old?.errorTypes[type] ?? 0) +
                      (miss.errorTypes[type] ?? 0)) >
                  0)
                type:
                    (old?.errorTypes[type] ?? 0) + (miss.errorTypes[type] ?? 0),
          },
        );
      }
    }
  }
  return items.values.toList();
}

String? buildInsight(List<SubjectStat> stats, int attemptCount) {
  if (attemptCount < minTrendAttempts) return null;
  final changed = stats.where((s) => s.change != null).toList()
    ..sort((a, b) => b.change!.compareTo(a.change!));
  if (changed.isEmpty) return null;
  final best = changed.first;
  final worst = changed.last;
  final up = best.change! >= _insightThreshold
      ? '${best.name} yükseliyor'
      : null;
  final down = worst.change! <= -_insightThreshold
      ? '${worst.name} düşüyor'
      : null;
  final prefix = 'Son $attemptCount denemede';
  if (up != null && down != null) return '$prefix $up, $down.';
  if (up != null) return '$prefix en çok $up.';
  if (down != null) return '$prefix en çok $down.';
  return '$prefix netlerin dengeli.';
}

List<SubjectEntry> selectSubjectEntries({
  required List<Attempt> attempts,
  required String subjectId,
  required SubjectSource source,
  required AnalysisWindow window,
}) {
  final sorted = [...attempts]..sort(compareChronologically);
  final entries = <SubjectEntry>[];
  for (final attempt in sorted) {
    if (source == SubjectSource.general &&
        attempt.kind != AttemptKind.general) {
      continue;
    }
    if (source == SubjectSource.branch && attempt.kind != AttemptKind.branch) {
      continue;
    }
    for (final line in summarizeAttempt(attempt).bySubject) {
      if (line.subjectId != subjectId) continue;
      entries.add(
        SubjectEntry(
          attempt: attempt,
          line: line,
          rate: successRate(line.net, line.questionCount),
        ),
      );
    }
  }
  return _applyWindow(entries, window);
}

SubjectAnalysis buildSubjectAnalysis(List<SubjectEntry> entries) =>
    SubjectAnalysis(
      avgNet: _average(entries.map((e) => e.line.net)),
      avgRate: _average(entries.map((e) => e.rate)),
      avgWrong: _average(entries.map((e) => e.line.wrong)),
      avgBlank: _average(entries.map((e) => e.line.blank)),
      rateChange: _change([for (final e in entries) e.rate]),
    );
