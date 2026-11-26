import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/dev/demo_data.dart';
import 'package:yks_deneme_takip/domain/analytics.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/domain/validation.dart';

void main() {
  final attempts = buildDemoAttempts(today: DateTime(2026, 11, 26));

  test('örnek denemeler geçerlidir', () {
    for (final a in attempts) {
      expect(validateAttempt(a), isEmpty, reason: a.id);
    }
  });

  test('yaklaşık 6 ay ve her ders için branş vardır', () {
    final dates = attempts.map((a) => a.date).toList()..sort();
    expect(
      DateTime(2026, 11, 26).difference(DateTime.parse(dates.first)).inDays,
      greaterThan(150),
    );
    final branchSubjects = attempts
        .where((a) => a.kind == AttemptKind.branch)
        .map((a) => a.results.single.subjectId)
        .toSet();
    for (final test in [
      ...getTestsForAttempt(ExamType.tyt, null),
      ...getTestsForAttempt(ExamType.ayt, Track.say),
    ]) {
      for (final s in test.subjects) {
        expect(branchSubjects, contains(s.id));
      }
    }
  });

  test('deterministiktir ve konu sebepleri vardır', () {
    expect(
      buildDemoAttempts(
        today: DateTime(2026, 11, 26),
      ).map((a) => a.toJson()).toList(),
      attempts.map((a) => a.toJson()).toList(),
    );
    expect(
      attempts
          .expand((a) => a.results)
          .expand((r) => r.topicMisses)
          .any((m) => m.errorTypes.isNotEmpty),
      isTrue,
    );
  });

  test('id değerleri benzersizdir', () {
    expect(attempts.map((a) => a.id).toSet().length, attempts.length);
  });

  test('netler zamanla yükselir', () {
    double avgNet(Iterable<Attempt> list) =>
        list.map((a) => a.results.fold(0.0, _net)).reduce((a, b) => a + b) /
        list.length;
    for (final exam in ExamType.values) {
      final general =
          attempts
              .where((a) => a.kind == AttemptKind.general && a.exam == exam)
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
      final first = avgNet(general.take(4));
      final last = avgNet(general.skip(general.length - 4));
      expect(last - first, greaterThan(10), reason: exam.name);
    }
  });

  test('kronik konular baskın sebepleriyle öne çıkar', () {
    final top = rankSubjectTopics(attempts, 'tyt.matematik', limit: 2);
    expect(top.map((t) => t.topicId).toSet(), {
      'tyt.matematik.uslu-sayilar',
      'tyt.matematik.carpanlara-ayirma',
    });
    final byId = {for (final t in top) t.topicId: t};
    expect(
      byId['tyt.matematik.uslu-sayilar']!.dominantErrorType,
      ErrorType.attention,
    );
    expect(
      byId['tyt.matematik.carpanlara-ayirma']!.dominantErrorType,
      ErrorType.knowledge,
    );
    final fizik = rankSubjectTopics(attempts, 'tyt.fizik', limit: 2);
    expect(
      fizik.map((t) => t.dominantErrorType),
      contains(ErrorType.calculation),
    );
  });

  test('örnek profil hedefleri', () {
    expect(demoProfile.id, 'me');
    expect(demoProfile.name, 'Deniz');
    expect(demoProfile.track, Track.say);
    expect(demoProfile.targets, {ExamType.tyt: 95.0, ExamType.ayt: 60.0});
  });
}

double _net(double sum, SubjectResult r) => sum + r.correct - r.wrong / 4;
