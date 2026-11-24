import 'catalog_types.dart';
import 'exams.dart';

export 'catalog_types.dart';
export 'exams.dart' show appCatalog;

const String _unknownSubject = 'Bilinmeyen ders';
const String _unknownTopic = 'Bilinmeyen konu';

final Map<String, SubjectDef> _appSubjects = _indexSubjects(appCatalog);
final Map<String, String> _appTopicNames = _indexTopicNames(appCatalog);

Map<String, SubjectDef> _indexSubjects(Catalog catalog) => {
  for (final exam in catalog.exams.values)
    for (final test in exam.tests)
      for (final subject in test.subjects) subject.id: subject,
};

Map<String, String> _indexTopicNames(Catalog catalog) => {
  for (final subject in _indexSubjects(catalog).values)
    for (final group in subject.topicGroups)
      for (final topic in group.topics) topic.id: topic.name,
};

ExamDef getExam(ExamType exam) => appCatalog.exams[exam]!;

/// Genel denemede çözülen testleri döndürür. AYT için alan zorunludur.
List<TestDef> getTestsForAttempt(ExamType exam, Track? track) {
  final tests = getExam(exam).tests;
  if (exam == ExamType.tyt) return tests;
  if (track == null) {
    throw ArgumentError.notNull('track');
  }
  final ids = appCatalog.trackTests[track]!;
  return [for (final id in ids) tests.firstWhere((test) => test.id == id)];
}

SubjectDef? getSubject(String subjectId) => _appSubjects[subjectId];

String getSubjectName(String subjectId, {Catalog catalog = appCatalog}) {
  final subjects = identical(catalog, appCatalog)
      ? _appSubjects
      : _indexSubjects(catalog);
  return subjects[subjectId]?.name ??
      catalog.retiredNames[subjectId] ??
      _unknownSubject;
}

String getTopicName(String topicId, {Catalog catalog = appCatalog}) {
  final names = identical(catalog, appCatalog)
      ? _appTopicNames
      : _indexTopicNames(catalog);
  return names[topicId] ?? catalog.retiredNames[topicId] ?? _unknownTopic;
}

int getMaxNet(ExamType exam, Track? track) => getTestsForAttempt(exam, track)
    .expand((test) => test.subjects)
    .fold(0, (sum, subject) => sum + subject.questionCount);
