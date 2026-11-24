enum ExamType { tyt, ayt }

enum Track { say, ea, soz }

class TopicDef {
  const TopicDef(this.id, this.name);

  final String id;
  final String name;
}

class TopicGroupDef {
  const TopicGroupDef(this.name, this.topics);

  final String name;
  final List<TopicDef> topics;
}

class SubjectDef {
  const SubjectDef({
    required this.id,
    required this.name,
    this.entryLabel,
    required this.questionCount,
    required this.topicGroups,
  });

  final String id;
  final String name;

  /// Net giriş satırında [name] yerine gösterilir.
  final String? entryLabel;
  final int questionCount;
  final List<TopicGroupDef> topicGroups;
}

class TestDef {
  const TestDef({required this.id, required this.name, required this.subjects});

  final String id;
  final String name;
  final List<SubjectDef> subjects;
}

class ExamDef {
  const ExamDef({
    required this.id,
    required this.durationMinutes,
    required this.tests,
  });

  final ExamType id;
  final int durationMinutes;
  final List<TestDef> tests;
}

class Catalog {
  const Catalog({
    required this.version,
    required this.exams,
    required this.trackTests,
    required this.retiredNames,
  });

  final String version;
  final Map<ExamType, ExamDef> exams;
  final Map<Track, List<String>> trackTests;

  /// Katalogdan çıkan ders ve konuların eski kayıtlarda görünecek adları.
  final Map<String, String> retiredNames;
}
