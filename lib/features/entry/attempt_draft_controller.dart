import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../catalog/catalog.dart';
import '../../data/app_repository.dart';
import '../../domain/attempt_factory.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../domain/publishers.dart';
import '../../shared/dates.dart';

class AttemptDraftController extends ChangeNotifier {
  AttemptDraftController(this._repository);

  static const _saveDelay = Duration(milliseconds: 300);

  final AppRepository _repository;
  AttemptDraft? _draft;
  Timer? _timer;
  bool _dirty = false;
  bool _resumed = false;
  bool _notFound = false;
  late Track _profileTrack;

  AttemptDraft? get draft => _draft;
  Attempt get attempt => _draft!.attempt;
  bool get isEditing => _draft?.editingAttemptId != null;
  bool get resumed => _resumed;
  bool get notFound => _notFound;
  Track get profileTrack => _profileTrack;

  bool get hasEntries => attempt.results.any(
    (r) => r.correct > 0 || r.wrong > 0 || r.topicMisses.isNotEmpty,
  );

  /// Kullanıcının önceki denemelerindeki yayınlar, yeniden eskiye.
  List<String> get publishers => _publishers;
  List<String> _publishers = const [];

  Future<void> open(Profile profile, {String? editAttemptId}) async {
    _profileTrack = profile.track;
    _publishers = knownPublishers(await _repository.listAttempts());
    if (editAttemptId != null) {
      final attempt = await _repository.getAttempt(editAttemptId);
      if (attempt == null) {
        _notFound = true;
      } else {
        AttemptDraft? saved;
        try {
          saved = await _repository.getEditDraft(editAttemptId);
        } on FormatException {
          saved = null;
        }
        _resumed = saved != null;
        _draft =
            saved?.copyWith(step: 1) ??
            _wrap(attempt, step: 1, editingId: attempt.id);
      }
      notifyListeners();
      return;
    }
    AttemptDraft? saved;
    try {
      saved = await _repository.getDraft();
    } on FormatException {
      saved = null;
    }
    _resumed = saved != null;
    // Devam ederken tarih ve yarım deneme uyarısı görünsün diye ilk adım açılır.
    _draft =
        saved?.copyWith(step: 1) ??
        _wrap(_newGeneral(ExamType.tyt, null), step: 1);
    notifyListeners();
  }

  AttemptDraft _wrap(Attempt attempt, {required int step, String? editingId}) =>
      AttemptDraft(
        id: 'current',
        step: step,
        editingAttemptId: editingId,
        attempt: attempt,
        updatedAt: _now(),
      );

  String _now() => DateTime.now().toIso8601String();

  Attempt _newGeneral(
    ExamType exam,
    Track? track, {
    String? id,
    String? date,
    String? publisher,
  }) => createEmptyAttempt(
    id: id ?? const Uuid().v4(),
    exam: exam,
    track: track,
    date: date ?? toLocalDateString(DateTime.now()),
    publisher: publisher,
    now: _now(),
  );

  /// Sınav türü, alan veya ders değişince satırları yeniden kurar.
  void configure({
    required AttemptKind kind,
    required ExamType exam,
    Track? track,
    String? subjectId,
  }) {
    final current = attempt;
    final Attempt next;
    if (kind == AttemptKind.general) {
      next = _newGeneral(
        exam,
        exam == ExamType.ayt ? (track ?? _profileTrack) : null,
        id: current.id,
        date: current.date,
        publisher: current.publisher,
      );
    } else {
      final subject =
          getSubject(subjectId ?? '') ??
          getExam(exam).tests.first.subjects.first;
      next = createEmptyBranchAttempt(
        id: current.id,
        exam: exam,
        subjectId: subject.id,
        questionCount: subject.questionCount,
        date: current.date,
        publisher: current.publisher,
        now: _now(),
      );
    }
    _apply(_draft!.copyWith(attempt: next));
  }

  void update(Attempt Function(Attempt attempt) change) =>
      _apply(_draft!.copyWith(attempt: change(attempt)));

  void updateResult(
    String subjectId,
    SubjectResult Function(SubjectResult result) change,
  ) => update(
    (attempt) => attempt.copyWith(
      results: [
        for (final result in attempt.results)
          result.subjectId == subjectId ? change(result) : result,
      ],
    ),
  );

  /// Kayda gidecek hal: düzenlenemeyen eski ders düzeyi hata türleri yeni
  /// sınıra yalnızca burada kırpılır, taslak olduğu gibi kalır.
  Attempt get attemptForSave => attempt.copyWith(
    results: [for (final r in attempt.results) _trimLegacyTypes(r)],
  );

  SubjectResult _trimLegacyTypes(SubjectResult r) {
    if (r.errorTypes.isEmpty) return r;
    final blank = calcBlank(r.questionCount, r.correct, r.wrong);
    // Konu sebepleri zaten sayılan hataları düşer; eski sayaç kalan payla sınırlı.
    final topicTotal = r.topicMisses.fold(
      0,
      (sum, m) => sum + m.errorTypeTotal,
    );
    final limit = max<int>(0, r.wrong + max<int>(blank, 0) - topicTotal);
    return r.copyWith(errorTypes: trimErrorTypes(r.errorTypes, limit));
  }

  void setStep(int step) {
    _apply(_draft!.copyWith(step: step));
    unawaited(flush());
  }

  void _apply(AttemptDraft next) {
    _draft = next.copyWith(updatedAt: _now());
    _dirty = true;
    notifyListeners();
    _timer?.cancel();
    _timer = Timer(_saveDelay, () => unawaited(flush()));
  }

  Future<void> flush() async {
    _timer?.cancel();
    final draft = _draft;
    if (!_dirty || draft == null) return;
    _dirty = false;
    await _repository.saveDraft(draft);
  }

  /// Yarım denemeyi siler. Düzenlemede kayıtlı hale, yenide boş denemeye döner.
  Future<void> discard() async {
    _timer?.cancel();
    _dirty = false;
    _resumed = false;
    final editingId = _draft?.editingAttemptId;
    if (editingId != null) {
      await _repository.clearEditDraft();
      final attempt = await _repository.getAttempt(editingId);
      if (attempt != null) {
        _draft = _wrap(attempt, step: 1, editingId: editingId);
      }
    } else {
      await _repository.clearDraft();
      _draft = _wrap(_newGeneral(ExamType.tyt, null), step: 1);
    }
    notifyListeners();
  }

  /// Kullanıcı düzenlemeden kaydetmeden çıkınca taslağı temizler.
  Future<void> abandonEdit() async {
    _timer?.cancel();
    _dirty = false;
    await _repository.clearEditDraft();
  }

  /// Denemeyi doğrulayıp kaydeder. Geçersizse istisna fırlatır.
  Future<Attempt> save() async {
    _timer?.cancel();
    final saved = attemptForSave.copyWith(updatedAt: _now());
    await _repository.saveAttempt(saved);
    _dirty = false;
    if (isEditing) {
      await _repository.clearEditDraft();
    } else {
      await _repository.clearDraft();
    }
    return saved;
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_dirty) unawaited(flush());
    super.dispose();
  }
}
