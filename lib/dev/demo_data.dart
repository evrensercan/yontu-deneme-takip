import 'dart:math';

import '../catalog/catalog.dart';
import '../domain/attempt_factory.dart';
import '../domain/models.dart';
import '../shared/dates.dart';

// Geliştirici için 6 aylık örnek hesap verisi. Yalnızca debug modda kullanılır.

const String _demoStamp = '2026-05-28T09:00:00.000';

const Profile demoProfile = Profile(
  id: 'me',
  name: 'Deniz',
  track: Track.say,
  targets: {ExamType.tyt: 95, ExamType.ayt: 60},
  createdAt: _demoStamp,
  updatedAt: _demoStamp,
);

const int _weeks = 26;
const int _spanDays = _weeks * 7;

const List<String> _publishers = ['Yayın A', 'Yayın B', 'Yayın C', 'Yayın D'];

/// Netin belirgin düştüğü haftalar (bugünden geriye sayılır).
const Set<int> _dipWeeks = {18, 9};

/// Ders başına ilk ve son başarı oranı (net / soru).
const Map<String, (double, double)> _rates = {
  'tyt.turkce': (0.70, 0.84),
  'tyt.tarih': (0.60, 0.80),
  'tyt.cografya': (0.55, 0.80),
  'tyt.felsefe': (0.65, 0.85),
  'tyt.din': (0.70, 0.85),
  'tyt.matematik': (0.45, 0.72),
  'tyt.fizik': (0.35, 0.62),
  'tyt.kimya': (0.40, 0.65),
  'tyt.biyoloji': (0.45, 0.68),
  'ayt.matematik': (0.40, 0.65),
  'ayt.fizik': (0.40, 0.70),
  'ayt.kimya': (0.50, 0.75),
  'ayt.biyoloji': (0.55, 0.75),
};

/// Her derste iki kronik konu ve baskın hata sebebi.
const Map<String, List<(String, ErrorType)>> _chronic = {
  'tyt.turkce': [
    ('tyt.turkce.paragrafta-yardimci-dusunce', ErrorType.time),
    ('tyt.turkce.anlatim-bozukluklari', ErrorType.knowledge),
  ],
  'tyt.tarih': [
    ('tyt.tarih.osmanli-kultur-ve-medeniyeti', ErrorType.knowledge),
    ('tyt.tarih.milli-mucadele', ErrorType.attention),
  ],
  'tyt.cografya': [
    ('tyt.cografya.harita-bilgisi', ErrorType.calculation),
    ('tyt.cografya.iklim-bilgisi', ErrorType.knowledge),
  ],
  'tyt.felsefe': [
    ('tyt.felsefe.bilgi-felsefesi', ErrorType.knowledge),
    ('tyt.felsefe.ahlak-felsefesi', ErrorType.attention),
  ],
  'tyt.din': [
    ('tyt.din.vahiy-ve-akil', ErrorType.knowledge),
    ('tyt.din.islam-ve-ibadet', ErrorType.attention),
  ],
  'tyt.matematik': [
    ('tyt.matematik.uslu-sayilar', ErrorType.attention),
    ('tyt.matematik.carpanlara-ayirma', ErrorType.knowledge),
  ],
  'tyt.fizik': [
    ('tyt.fizik.hareket', ErrorType.calculation),
    ('tyt.fizik.elektrik', ErrorType.knowledge),
  ],
  'tyt.kimya': [
    ('tyt.kimya.mol-kavrami', ErrorType.calculation),
    ('tyt.kimya.asit-baz-tuz', ErrorType.knowledge),
  ],
  'tyt.biyoloji': [
    ('tyt.biyoloji.kalitim', ErrorType.knowledge),
    ('tyt.biyoloji.hucre-bolunmeleri', ErrorType.attention),
  ],
  'ayt.matematik': [
    ('ayt.matematik.logaritma', ErrorType.knowledge),
    ('ayt.matematik.turev', ErrorType.calculation),
  ],
  'ayt.fizik': [
    ('ayt.fizik.itme-ve-momentum', ErrorType.calculation),
    ('ayt.fizik.manyetizma-ve-induksiyon', ErrorType.knowledge),
  ],
  'ayt.kimya': [
    ('ayt.kimya.kimyasal-denge', ErrorType.calculation),
    ('ayt.kimya.organik-bilesikler', ErrorType.knowledge),
  ],
  'ayt.biyoloji': [
    ('ayt.biyoloji.genetik-sifre-ve-protein-sentezi', ErrorType.knowledge),
    ('ayt.biyoloji.sinir-sistemi', ErrorType.attention),
  ],
};

/// Ders başına branş denemesi sayısı.
const Map<String, int> _branchCounts = {
  'tyt.turkce': 7,
  'tyt.matematik': 7,
  'tyt.tarih': 3,
  'tyt.cografya': 3,
  'tyt.felsefe': 3,
  'tyt.din': 3,
  'tyt.fizik': 4,
  'tyt.kimya': 4,
  'tyt.biyoloji': 4,
  'ayt.matematik': 7,
  'ayt.fizik': 5,
  'ayt.kimya': 5,
  'ayt.biyoloji': 5,
};

/// Kronik olmayan konulardaki sebep dağılımı.
const List<ErrorType> _scatterReasons = [
  ErrorType.knowledge,
  ErrorType.knowledge,
  ErrorType.attention,
  ErrorType.attention,
  ErrorType.calculation,
  ErrorType.time,
];

const double _chronicShare = 0.45;
const double _dominantShare = 0.85;
const double _reasonShare = 0.9;

List<Attempt> buildDemoAttempts({required DateTime today, int seed = 7}) =>
    _DemoBuilder(today, Random(seed)).build();

class _DemoBuilder {
  _DemoBuilder(this._today, this._random);

  final DateTime _today;
  final Random _random;

  List<Attempt> build() => [..._generalAttempts(), ..._branchAttempts()];

  Iterable<Attempt> _generalAttempts() sync* {
    for (var week = _weeks - 1; week >= 0; week--) {
      final daysAgo = week * 7 + 1;
      final form = (_dipWeeks.contains(week) ? -0.08 : 0.0) + _jitter(0.03);
      yield _fill(
        createEmptyAttempt(
          id: 'demo-tyt-$week',
          exam: ExamType.tyt,
          date: _date(daysAgo),
          publisher: _publisher(),
          now: _stamp(daysAgo, 13),
        ),
        _progress(daysAgo),
        form,
      );
      if (week.isOdd) continue;
      yield _fill(
        createEmptyAttempt(
          id: 'demo-ayt-$week',
          exam: ExamType.ayt,
          track: Track.say,
          date: _date(daysAgo - 1),
          publisher: _publisher(),
          now: _stamp(daysAgo - 1, 13),
        ),
        _progress(daysAgo - 1),
        form,
      );
    }
  }

  Iterable<Attempt> _branchAttempts() sync* {
    var index = 0;
    for (final MapEntry(key: subjectId, value: count)
        in _branchCounts.entries) {
      final exam = subjectId.startsWith('tyt.') ? ExamType.tyt : ExamType.ayt;
      for (var i = 0; i < count; i++) {
        final slot = ((i + 0.5) * (_spanDays - 6) / count).round();
        final daysAgo = (slot + _random.nextInt(5)).clamp(2, _spanDays - 2);
        yield _fill(
          createEmptyBranchAttempt(
            id: 'demo-brans-${index++}',
            exam: exam,
            subjectId: subjectId,
            questionCount: _branchQuestionCount(subjectId),
            date: _date(daysAgo),
            publisher: _publisher(),
            now: _stamp(daysAgo, 19),
          ),
          _progress(daysAgo),
          _jitter(0.03),
        );
      }
    }
  }

  Attempt _fill(Attempt attempt, double progress, double form) =>
      attempt.copyWith(
        results: [
          for (final result in attempt.results) _result(result, progress, form),
        ],
      );

  SubjectResult _result(SubjectResult result, double progress, double form) {
    final (start, end) = _rates[result.subjectId]!;
    final rate = (start + (end - start) * progress + form + _jitter(0.06))
        .clamp(0.05, 0.97);
    final count = result.questionCount;
    final lost = count * (1 - rate);
    final wrongShare = 0.55 + _random.nextDouble() * 0.25;
    final wrong = (lost * wrongShare / 1.25).round();
    final blank = (lost - wrong * 1.25).round().clamp(0, count - wrong);
    return result.copyWith(
      correct: count - wrong - blank,
      wrong: wrong,
      topicMisses: _topicMisses(result.subjectId, wrong, blank),
    );
  }

  /// Yanlış ve boşların çoğunu konulara, çoğuna da sebep dağıtır.
  List<TopicMiss> _topicMisses(String subjectId, int wrong, int blank) {
    final wrongs = <String, int>{};
    final blanks = <String, int>{};
    final reasons = <String, Map<ErrorType, int>>{};
    // Boşlar da yanlışlar gibi sebep alabilir; çoğunluk için ikisi de sayılır.
    void addReason(String topicId) {
      if (_random.nextDouble() >= _reasonShare) return;
      final type = _pickReason(subjectId, topicId);
      final counts = reasons.putIfAbsent(topicId, () => {});
      counts[type] = (counts[type] ?? 0) + 1;
    }

    for (var i = 0; i < _tagged(wrong); i++) {
      final topicId = _pickTopic(subjectId);
      wrongs[topicId] = (wrongs[topicId] ?? 0) + 1;
      addReason(topicId);
    }
    for (var i = 0; i < _tagged(blank); i++) {
      final topicId = _pickTopic(subjectId);
      blanks[topicId] = (blanks[topicId] ?? 0) + 1;
      addReason(topicId);
    }
    return [
      for (final topicId in _topicIds(subjectId))
        if (wrongs.containsKey(topicId) || blanks.containsKey(topicId))
          TopicMiss(
            topicId: topicId,
            wrong: wrongs[topicId] ?? 0,
            blank: blanks[topicId] ?? 0,
            errorTypes: reasons[topicId] ?? const {},
          ),
    ];
  }

  int _tagged(int count) =>
      (count * (0.7 + _random.nextDouble() * 0.2)).round();

  String _pickTopic(String subjectId) {
    if (_random.nextDouble() < _chronicShare) {
      final chronic = _chronic[subjectId]!;
      return chronic[_random.nextInt(chronic.length)].$1;
    }
    final ids = _topicIds(subjectId);
    return ids[_random.nextInt(ids.length)];
  }

  ErrorType _pickReason(String subjectId, String topicId) {
    for (final (id, dominant) in _chronic[subjectId]!) {
      if (id == topicId && _random.nextDouble() < _dominantShare) {
        return dominant;
      }
    }
    return _scatterReasons[_random.nextInt(_scatterReasons.length)];
  }

  int _branchQuestionCount(String subjectId) {
    final options = getSubject(subjectId)!.questionCount >= 24
        ? const [30, 40]
        : const [20, 25];
    return options[_random.nextInt(options.length)];
  }

  String _publisher() => _publishers[_random.nextInt(_publishers.length)];

  double _jitter(double amount) => (_random.nextDouble() * 2 - 1) * amount;

  /// 0 en eski, 1 bugün.
  double _progress(int daysAgo) => (1 - daysAgo / _spanDays).clamp(0.0, 1.0);

  DateTime _day(int daysAgo) =>
      DateTime(_today.year, _today.month, _today.day - daysAgo);

  String _date(int daysAgo) => toLocalDateString(_day(daysAgo));

  String _stamp(int daysAgo, int hour) {
    final day = _day(daysAgo);
    return DateTime(day.year, day.month, day.day, hour).toIso8601String();
  }
}

List<String> _topicIds(String subjectId) => [
  for (final group in getSubject(subjectId)!.topicGroups)
    for (final topic in group.topics) topic.id,
];
