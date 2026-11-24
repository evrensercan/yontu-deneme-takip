import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/domain/analytics.dart';
import 'package:yks_deneme_takip/domain/calendar.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/shared/dates.dart';

import '../data/data_fixtures.dart';

List<Attempt> manyAttempts(int count) {
  final start = DateTime(2025, 1, 1);
  return [
    for (var i = 0; i < count; i++)
      () {
        final a = attemptOn(
          'a$i',
          toLocalDateString(start.add(Duration(days: i))),
        );
        return a.copyWith(
          results: [
            for (final r in a.results)
              r.copyWith(
                correct: (i * 7 + r.questionCount) % (r.questionCount ~/ 2),
                wrong: i % 5,
                topicMisses: r.subjectId == 'tyt.turkce'
                    ? [
                        TopicMiss(
                          topicId: 'tyt.turkce.sozcukte-anlam',
                          wrong: i % 3,
                          blank: 0,
                        ),
                      ]
                    : const [],
              ),
          ],
        );
      }(),
  ].reversed.toList();
}

void main() {
  test('500 denemeyle analiz hesapları yarım saniyenin altında', () {
    final attempts = manyAttempts(500);
    final watch = Stopwatch()..start();
    buildSubjectStats(attempts);
    rankTopicPriorities(attempts);
    buildNetTrend(attempts);
    groupAttemptsByMonth(attempts);
    watch.stop();
    expect(watch.elapsedMilliseconds, lessThan(500));
  });
}
