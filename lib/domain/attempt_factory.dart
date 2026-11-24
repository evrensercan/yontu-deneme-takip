import '../catalog/catalog.dart';
import 'models.dart';

/// Tek dersten, öğrencinin girdiği soru sayısıyla boş branş denemesi oluşturur.
Attempt createEmptyBranchAttempt({
  required String id,
  required ExamType exam,
  required String subjectId,
  required int questionCount,
  required String date,
  String? publisher,
  required String now,
}) {
  final belongsToExam = getExam(
    exam,
  ).tests.expand((test) => test.subjects).any((s) => s.id == subjectId);
  if (!belongsToExam) {
    throw ArgumentError.value(subjectId, 'subjectId', 'Bu sınavın dersi değil');
  }
  return Attempt(
    id: id,
    kind: AttemptKind.branch,
    exam: exam,
    track: null,
    catalogVersion: appCatalog.version,
    date: date,
    publisher: publisher,
    results: List.unmodifiable([
      SubjectResult(
        subjectId: subjectId,
        questionCount: questionCount,
        correct: 0,
        wrong: 0,
        topicMisses: const [],
      ),
    ]),
    createdAt: now,
    updatedAt: now,
  );
}

/// Katalogdaki soru sayılarını kopyalayarak boş bir deneme oluşturur.
Attempt createEmptyAttempt({
  required String id,
  required ExamType exam,
  Track? track,
  required String date,
  String? publisher,
  required String now,
  AttemptKind kind = AttemptKind.general,
}) {
  final attemptTrack = exam == ExamType.tyt ? null : track;
  return Attempt(
    id: id,
    kind: kind,
    exam: exam,
    track: attemptTrack,
    catalogVersion: appCatalog.version,
    date: date,
    publisher: publisher,
    results: List.unmodifiable([
      for (final test in getTestsForAttempt(exam, attemptTrack))
        for (final subject in test.subjects)
          SubjectResult(
            subjectId: subject.id,
            questionCount: subject.questionCount,
            correct: 0,
            wrong: 0,
            topicMisses: const [],
          ),
    ]),
    createdAt: now,
    updatedAt: now,
  );
}
