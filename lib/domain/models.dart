import '../catalog/catalog_types.dart';

enum AttemptKind { general, branch }

const String backupAppId = 'yks-deneme-takip';
const int currentBackupVersion = 1;
const int maxBranchQuestions = 200;

const Map<ExamType, String> _examNames = {
  ExamType.tyt: 'TYT',
  ExamType.ayt: 'AYT',
};
const Map<Track, String> _trackNames = {
  Track.say: 'SAY',
  Track.ea: 'EA',
  Track.soz: 'SOZ',
};
const Map<AttemptKind, String> _kindNames = {
  AttemptKind.general: 'general',
  AttemptKind.branch: 'branch',
};

/// Yanlış veya boş sorunun nedeni. Ders bazında, isteğe bağlı.
enum ErrorType { knowledge, attention, calculation, time }

const Map<ErrorType, String> _errorTypeNames = {
  ErrorType.knowledge: 'knowledge',
  ErrorType.attention: 'attention',
  ErrorType.calculation: 'calculation',
  ErrorType.time: 'time',
};

/// `copyWith` içinde "değiştirme" ile "null yap" ayrımı için kullanılır.
const Object _unset = Object();

class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.track,
    required this.targets,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    final targets = _map(json, 'targets');
    return Profile(
      id: _string(json, 'id'),
      name: _string(json, 'name'),
      track: _enumValue(_trackNames, _string(json, 'track'), 'track'),
      targets: Map.unmodifiable({
        for (final entry in _examNames.entries)
          entry.key: _double(targets, entry.value),
      }),
      createdAt: _string(json, 'createdAt'),
      updatedAt: _string(json, 'updatedAt'),
    );
  }

  final String id;
  final String name;
  final Track track;
  final Map<ExamType, double> targets;
  final String createdAt;
  final String updatedAt;

  Profile copyWith({
    String? name,
    Track? track,
    Map<ExamType, double>? targets,
    String? updatedAt,
  }) => Profile(
    id: id,
    name: name ?? this.name,
    track: track ?? this.track,
    targets: targets ?? this.targets,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'track': _trackNames[track],
    'targets': {
      for (final entry in targets.entries) _examNames[entry.key]!: entry.value,
    },
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}

class TopicMiss {
  const TopicMiss({
    required this.topicId,
    required this.wrong,
    required this.blank,
    this.errorTypes = const {},
  });

  factory TopicMiss.fromJson(Map<String, dynamic> json) => TopicMiss(
    topicId: _string(json, 'topicId'),
    wrong: _int(json, 'wrong'),
    blank: _int(json, 'blank'),
    errorTypes: json['errorTypes'] == null
        ? const {}
        : _errorTypes(_map(json, 'errorTypes')),
  );

  final String topicId;
  final int wrong;
  final int blank;

  /// Konu bazlı hata sebebi sayaçları. Toplamı yanlış + boşu aşamaz.
  final Map<ErrorType, int> errorTypes;

  int get errorTypeTotal => errorTypes.values.fold(0, (sum, v) => sum + v);

  /// Yanlış/boş değişince sebepler yeni toplama kırpılır.
  TopicMiss copyWith({
    int? wrong,
    int? blank,
    Map<ErrorType, int>? errorTypes,
  }) {
    final newWrong = wrong ?? this.wrong;
    final newBlank = blank ?? this.blank;
    return TopicMiss(
      topicId: topicId,
      wrong: newWrong,
      blank: newBlank,
      errorTypes: trimErrorTypes(
        errorTypes ?? this.errorTypes,
        newWrong + newBlank,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    final types = {
      for (final type in ErrorType.values)
        if ((errorTypes[type] ?? 0) != 0)
          _errorTypeNames[type]!: errorTypes[type],
    };
    return {
      'topicId': topicId,
      'wrong': wrong,
      'blank': blank,
      if (types.isNotEmpty) 'errorTypes': types,
    };
  }
}

/// Sebep toplamını [limit]e indirir: önce süre, sonra işlem, dikkat, en son bilgi düşer.
Map<ErrorType, int> trimErrorTypes(Map<ErrorType, int> types, int limit) {
  var excess = types.values.fold(0, (sum, v) => sum + v) - limit;
  final result = <ErrorType, int>{};
  for (final type in ErrorType.values.reversed) {
    var count = types[type] ?? 0;
    if (excess > 0 && count > 0) {
      final cut = count < excess ? count : excess;
      count -= cut;
      excess -= cut;
    }
    if (count > 0) result[type] = count;
  }
  return Map.unmodifiable({
    for (final type in ErrorType.values)
      if (result.containsKey(type)) type: result[type]!,
  });
}

class SubjectResult {
  const SubjectResult({
    required this.subjectId,
    required this.questionCount,
    required this.correct,
    required this.wrong,
    required this.topicMisses,
    this.errorTypes = const {},
  });

  factory SubjectResult.fromJson(Map<String, dynamic> json) => SubjectResult(
    subjectId: _string(json, 'subjectId'),
    questionCount: _int(json, 'questionCount'),
    correct: _int(json, 'correct'),
    wrong: _int(json, 'wrong'),
    topicMisses: List.unmodifiable(
      _list(
        json,
        'topicMisses',
      ).map((item) => TopicMiss.fromJson(_asMap(item))),
    ),
    errorTypes: json['errorTypes'] == null
        ? const {}
        : _errorTypes(_map(json, 'errorTypes')),
  );

  final String subjectId;

  /// Kayıt anındaki soru sayısı. Katalog değişse de eski deneme bozulmaz.
  final int questionCount;
  final int correct;
  final int wrong;
  final List<TopicMiss> topicMisses;

  /// Hata türü sayaçları. Eski kayıtlarda boştur.
  final Map<ErrorType, int> errorTypes;

  int get errorTypeTotal => errorTypes.values.fold(0, (sum, v) => sum + v);

  SubjectResult copyWith({
    int? questionCount,
    int? correct,
    int? wrong,
    List<TopicMiss>? topicMisses,
    Map<ErrorType, int>? errorTypes,
  }) => SubjectResult(
    subjectId: subjectId,
    questionCount: questionCount ?? this.questionCount,
    correct: correct ?? this.correct,
    wrong: wrong ?? this.wrong,
    topicMisses: topicMisses ?? this.topicMisses,
    errorTypes: errorTypes ?? this.errorTypes,
  );

  Map<String, dynamic> toJson() {
    final types = {
      for (final type in ErrorType.values)
        if ((errorTypes[type] ?? 0) != 0)
          _errorTypeNames[type]!: errorTypes[type],
    };
    return {
      'subjectId': subjectId,
      'questionCount': questionCount,
      'correct': correct,
      'wrong': wrong,
      'topicMisses': [for (final miss in topicMisses) miss.toJson()],
      if (types.isNotEmpty) 'errorTypes': types,
    };
  }
}

// Sıfır ve negatif sayaçlar atılır.
Map<ErrorType, int> _errorTypes(Map<String, dynamic> json) => Map.unmodifiable({
  for (final key in json.keys)
    if (_int(json, key) > 0)
      _enumValue(_errorTypeNames, key, 'errorTypes'): _int(json, key),
});

class Attempt {
  const Attempt({
    required this.id,
    required this.kind,
    required this.exam,
    required this.track,
    required this.catalogVersion,
    required this.date,
    required this.publisher,
    required this.results,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Attempt.fromJson(Map<String, dynamic> json) {
    final track = _nullableString(json, 'track');
    return Attempt(
      id: _string(json, 'id'),
      kind: _enumValue(_kindNames, _string(json, 'kind'), 'kind'),
      exam: _enumValue(_examNames, _string(json, 'exam'), 'exam'),
      track: track == null ? null : _enumValue(_trackNames, track, 'track'),
      catalogVersion: _string(json, 'catalogVersion'),
      date: _localDate(json, 'date'),
      publisher: _nullableString(json, 'publisher'),
      results: List.unmodifiable(
        _list(
          json,
          'results',
        ).map((item) => SubjectResult.fromJson(_asMap(item))),
      ),
      createdAt: _string(json, 'createdAt'),
      updatedAt: _string(json, 'updatedAt'),
    );
  }

  final String id;
  final AttemptKind kind;
  final ExamType exam;

  /// TYT için null, AYT için kayıt anındaki alan.
  final Track? track;
  final String catalogVersion;

  /// Yerel gün: `YYYY-MM-DD`.
  final String date;
  final String? publisher;
  final List<SubjectResult> results;
  final String createdAt;
  final String updatedAt;

  Attempt copyWith({
    String? date,
    Object? publisher = _unset,
    List<SubjectResult>? results,
    String? updatedAt,
  }) => Attempt(
    id: id,
    kind: kind,
    exam: exam,
    track: track,
    catalogVersion: catalogVersion,
    date: date ?? this.date,
    publisher: identical(publisher, _unset)
        ? this.publisher
        : publisher as String?,
    results: results ?? this.results,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': _kindNames[kind],
    'exam': _examNames[exam],
    'track': track == null ? null : _trackNames[track],
    'catalogVersion': catalogVersion,
    'date': date,
    'publisher': publisher,
    'results': [for (final result in results) result.toJson()],
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}

class AttemptDraft {
  const AttemptDraft({
    required this.id,
    required this.step,
    required this.editingAttemptId,
    required this.attempt,
    required this.updatedAt,
  });

  factory AttemptDraft.fromJson(Map<String, dynamic> json) {
    final step = _int(json, 'step');
    if (step < 1 || step > 3) {
      throw FormatException('Geçersiz taslak adımı: $step');
    }
    return AttemptDraft(
      id: _string(json, 'id'),
      step: step,
      editingAttemptId: _nullableString(json, 'editingAttemptId'),
      attempt: Attempt.fromJson(_map(json, 'attempt')),
      updatedAt: _string(json, 'updatedAt'),
    );
  }

  final String id;
  final int step;
  final String? editingAttemptId;
  final Attempt attempt;
  final String updatedAt;

  AttemptDraft copyWith({int? step, Attempt? attempt, String? updatedAt}) =>
      AttemptDraft(
        id: id,
        step: step ?? this.step,
        editingAttemptId: editingAttemptId,
        attempt: attempt ?? this.attempt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'step': step,
    'editingAttemptId': editingAttemptId,
    'attempt': attempt.toJson(),
    'updatedAt': updatedAt,
  };
}

class BackupFile {
  const BackupFile({
    required this.app,
    required this.backupVersion,
    required this.exportedAt,
    required this.catalogVersion,
    required this.profile,
    required this.attempts,
  });

  factory BackupFile.fromJson(Map<String, dynamic> json) => BackupFile(
    app: _string(json, 'app'),
    backupVersion: _int(json, 'backupVersion'),
    exportedAt: _string(json, 'exportedAt'),
    catalogVersion: _string(json, 'catalogVersion'),
    profile: Profile.fromJson(_map(json, 'profile')),
    attempts: List.unmodifiable(
      _list(json, 'attempts').map((item) => Attempt.fromJson(_asMap(item))),
    ),
  );

  final String app;
  final int backupVersion;
  final String exportedAt;
  final String catalogVersion;
  final Profile profile;
  final List<Attempt> attempts;

  Map<String, dynamic> toJson() => {
    'app': app,
    'backupVersion': backupVersion,
    'exportedAt': exportedAt,
    'catalogVersion': catalogVersion,
    'profile': profile.toJson(),
    'attempts': [for (final attempt in attempts) attempt.toJson()],
  };
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('"$key" metin olmalı');
}

String? _nullableString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('"$key" metin veya boş olmalı');
}

int _int(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('"$key" tam sayı olmalı');
}

double _double(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw FormatException('"$key" sayı olmalı');
}

List<dynamic> _list(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is List) return value;
  throw FormatException('"$key" liste olmalı');
}

Map<String, dynamic> _map(Map<String, dynamic> json, String key) =>
    _asMap(json[key]);

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) {
      if (key is String) return MapEntry(key, item);
      throw const FormatException('Nesne anahtarı metin olmalı');
    });
  }
  throw const FormatException('Nesne bekleniyordu');
}

T _enumValue<T>(Map<T, String> names, String value, String key) {
  for (final entry in names.entries) {
    if (entry.value == value) return entry.key;
  }
  throw FormatException('Geçersiz "$key": $value');
}

final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

String _localDate(Map<String, dynamic> json, String key) {
  final value = _string(json, key);
  final match = _datePattern.firstMatch(value);
  if (match != null) {
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime.utc(year, month, day);
    if (date.year == year && date.month == month && date.day == day) {
      return value;
    }
  }
  throw FormatException('Geçersiz tarih: $value');
}
