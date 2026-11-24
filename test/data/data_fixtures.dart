import 'package:drift/native.dart';
import 'package:yks_deneme_takip/catalog/catalog.dart';
import 'package:yks_deneme_takip/data/app_database.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';
import 'package:yks_deneme_takip/domain/attempt_factory.dart';
import 'package:yks_deneme_takip/domain/models.dart';

const String dataNow = '2026-11-24T10:00:00.000';

const Profile sampleProfile = Profile(
  id: 'me',
  name: 'Deniz',
  track: Track.ea,
  targets: {ExamType.tyt: 90, ExamType.ayt: 60},
  createdAt: dataNow,
  updatedAt: dataNow,
);

AppRepository memoryRepository() =>
    AppRepository(AppDatabase(NativeDatabase.memory()));

Attempt attemptOn(
  String id,
  String date, {
  String createdAt = dataNow,
  ExamType exam = ExamType.tyt,
  Track? track,
}) => createEmptyAttempt(
  id: id,
  exam: exam,
  track: track,
  date: date,
  now: createdAt,
);

Attempt overLimitAttempt(String id) {
  final attempt = attemptOn(id, '2026-11-24');
  return attempt.copyWith(
    results: [
      for (final result in attempt.results)
        result.subjectId == 'tyt.fizik'
            ? result.copyWith(correct: 6, wrong: 2)
            : result,
    ],
  );
}
