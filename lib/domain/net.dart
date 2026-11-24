import '../catalog/catalog.dart';
import 'models.dart';

const String otherTestId = 'other';
const String _otherTestName = 'Diğer';

double calcNet(int correct, int wrong) => correct - wrong / 4;

int calcBlank(int questionCount, int correct, int wrong) =>
    questionCount - correct - wrong;

/// Soru sayısı farklı sonuçları karşılaştırmak için `net / soru`.
double successRate(double net, int questionCount) =>
    questionCount <= 0 ? 0 : net / questionCount;

class NetLine {
  const NetLine({
    required this.questionCount,
    required this.correct,
    required this.wrong,
    required this.blank,
    required this.net,
  });

  final int questionCount;
  final int correct;
  final int wrong;
  final int blank;
  final double net;
}

class TestLine extends NetLine {
  TestLine({required this.testId, required this.name, required NetLine line})
    : super(
        questionCount: line.questionCount,
        correct: line.correct,
        wrong: line.wrong,
        blank: line.blank,
        net: line.net,
      );

  final String testId;
  final String name;
}

class SubjectLine extends NetLine {
  SubjectLine({
    required this.subjectId,
    required this.name,
    required NetLine line,
  }) : super(
         questionCount: line.questionCount,
         correct: line.correct,
         wrong: line.wrong,
         blank: line.blank,
         net: line.net,
       );

  final String subjectId;
  final String name;
}

class AttemptSummary {
  const AttemptSummary({
    required this.total,
    required this.byTest,
    required this.bySubject,
  });

  final NetLine total;
  final List<TestLine> byTest;
  final List<SubjectLine> bySubject;
}

AttemptSummary summarizeAttempt(Attempt attempt) {
  final bySubject = [
    for (final result in attempt.results)
      SubjectLine(
        subjectId: result.subjectId,
        name: getSubjectName(result.subjectId),
        line: _lineOf(result),
      ),
  ];

  final tests = getExam(attempt.exam).tests;
  final knownIds = {
    for (final test in tests)
      for (final subject in test.subjects) subject.id,
  };
  final byTest = <TestLine>[
    for (final test in tests)
      if (_linesIn(bySubject, test) case final lines when lines.isNotEmpty)
        TestLine(testId: test.id, name: test.name, line: _sum(lines)),
  ];
  final others = bySubject
      .where((line) => !knownIds.contains(line.subjectId))
      .toList();
  if (others.isNotEmpty) {
    byTest.add(
      TestLine(testId: otherTestId, name: _otherTestName, line: _sum(others)),
    );
  }

  return AttemptSummary(
    total: _sum(bySubject),
    byTest: List.unmodifiable(byTest),
    bySubject: List.unmodifiable(bySubject),
  );
}

NetLine _lineOf(SubjectResult result) => NetLine(
  questionCount: result.questionCount,
  correct: result.correct,
  wrong: result.wrong,
  blank: calcBlank(result.questionCount, result.correct, result.wrong),
  net: calcNet(result.correct, result.wrong),
);

List<SubjectLine> _linesIn(List<SubjectLine> lines, TestDef test) {
  final ids = {for (final subject in test.subjects) subject.id};
  return lines.where((line) => ids.contains(line.subjectId)).toList();
}

NetLine _sum(Iterable<NetLine> lines) {
  var questionCount = 0;
  var correct = 0;
  var wrong = 0;
  var blank = 0;
  var net = 0.0;
  for (final line in lines) {
    questionCount += line.questionCount;
    correct += line.correct;
    wrong += line.wrong;
    blank += line.blank;
    net += line.net;
  }
  return NetLine(
    questionCount: questionCount,
    correct: correct,
    wrong: wrong,
    blank: blank,
    net: net,
  );
}
