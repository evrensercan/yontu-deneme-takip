import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';

const String fixtureNow = '2026-11-24T10:00:00.000';

Attempt empty(ExamType exam, Track? track) => createEmptyAttempt(
  id: 'deneme-1',
  exam: exam,
  track: track,
  date: '2026-11-24',
  now: fixtureNow,
);

Attempt withResult(
  String subjectId, {
  required int correct,
  required int wrong,
  List<TopicMiss> misses = const [],
  int? questionCount,
}) {
  final exam = subjectId.startsWith('tyt') ? ExamType.tyt : ExamType.ayt;
  final attempt = empty(exam, exam == ExamType.ayt ? Track.say : null);
  return attempt.copyWith(
    results: [
      for (final result in attempt.results)
        result.subjectId == subjectId
            ? result.copyWith(
                correct: correct,
                wrong: wrong,
                topicMisses: misses,
                questionCount: questionCount,
              )
            : result,
    ],
  );
}
