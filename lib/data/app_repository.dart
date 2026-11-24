import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../domain/models.dart';
import '../domain/validation.dart';
import 'app_database.dart';

const String _profileId = 'me';
const String _draftId = 'current';
const String _editDraftId = 'edit';

const String settingLastBackupAt = 'lastBackupAt';
const String settingBackupReminderDismissedAt = 'backupReminderDismissedAt';

class AttemptValidationException implements Exception {
  const AttemptValidationException(this.issues);

  final List<ValidationIssue> issues;

  @override
  String toString() => 'AttemptValidationException(${issues.length} sorun)';
}

class AppRepository {
  AppRepository(this._db);

  final AppDatabase _db;

  Future<void> close() => _db.close();

  SimpleSelectStatement<$ProfilesTable, ProfileRow> get _profileQuery =>
      _db.select(_db.profiles)..where((table) => table.id.equals(_profileId));

  SimpleSelectStatement<$AttemptsTable, AttemptRow> get _attemptsQuery =>
      _db.select(_db.attempts)..orderBy([
        (table) => OrderingTerm.desc(table.date),
        (table) => OrderingTerm.desc(table.createdAt),
      ]);

  Future<Profile?> getProfile() async {
    final row = await _profileQuery.getSingleOrNull();
    return row == null ? null : _decodeProfile(row);
  }

  Stream<Profile?> watchProfile() => _profileQuery.watchSingleOrNull().map(
    (row) => row == null ? null : _decodeProfile(row),
  );

  Future<void> saveProfile(Profile profile) =>
      _db.into(_db.profiles).insertOnConflictUpdate(_profileCompanion(profile));

  Future<List<Attempt>> listAttempts() async =>
      _decodeAttempts(await _attemptsQuery.get());

  Stream<List<Attempt>> watchAttempts() =>
      _attemptsQuery.watch().map(_decodeAttempts);

  /// Listede atlanan (okunamayan) deneme sayısı; yedekte eksik kalanlar.
  Future<int> unreadableAttemptCount() async {
    final rows = await _attemptsQuery.get();
    return rows.length - _decodeAttempts(rows).length;
  }

  /// Okunamayan tek kayıt tüm listeyi bozmasın diye atlanır.
  List<Attempt> _decodeAttempts(List<AttemptRow> rows) {
    final attempts = <Attempt>[];
    for (final row in rows) {
      try {
        attempts.add(_decodeAttempt(row));
      } on FormatException catch (error) {
        debugPrint('Deneme ${row.id} okunamadı: $error');
      } on TypeError catch (error) {
        debugPrint('Deneme ${row.id} okunamadı: $error');
      }
    }
    return attempts;
  }

  Future<Attempt?> getAttempt(String id) async {
    final row = await (_db.select(
      _db.attempts,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    return row == null ? null : _decodeAttempt(row);
  }

  Future<void> saveAttempt(Attempt attempt) async {
    _ensureValid(attempt);
    await _db
        .into(_db.attempts)
        .insertOnConflictUpdate(_attemptCompanion(attempt));
  }

  Future<void> deleteAttempt(String id) =>
      (_db.delete(_db.attempts)..where((table) => table.id.equals(id))).go();

  Future<AttemptDraft?> getDraft() async {
    final row = await (_db.select(
      _db.drafts,
    )..where((table) => table.id.equals(_draftId))).getSingleOrNull();
    return row == null
        ? null
        : AttemptDraft.fromJson(
            jsonDecode(row.payload) as Map<String, dynamic>,
          );
  }

  /// Taslak yarım olabileceği için doğrulanmadan saklanır.
  Future<void> saveDraft(AttemptDraft draft) => _db
      .into(_db.drafts)
      .insertOnConflictUpdate(
        DraftsCompanion.insert(
          id: draft.editingAttemptId == null ? _draftId : _editDraftId,
          payload: jsonEncode(draft.toJson()),
        ),
      );

  Future<void> clearDraft() =>
      (_db.delete(_db.drafts)..where((t) => t.id.equals(_draftId))).go();

  /// Yalnızca aynı denemeye ait yarım düzenlemeyi döndürür.
  Future<AttemptDraft?> getEditDraft(String attemptId) async {
    final row = await (_db.select(
      _db.drafts,
    )..where((table) => table.id.equals(_editDraftId))).getSingleOrNull();
    if (row == null) return null;
    final draft = AttemptDraft.fromJson(
      jsonDecode(row.payload) as Map<String, dynamic>,
    );
    return draft.editingAttemptId == attemptId ? draft : null;
  }

  Future<void> clearEditDraft() =>
      (_db.delete(_db.drafts)..where((t) => t.id.equals(_editDraftId))).go();

  Future<String?> getSetting(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((table) => table.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Stream<Map<String, String>> watchSettings() => _db
      .select(_db.settings)
      .watch()
      .map((rows) => {for (final row in rows) row.key: row.value});

  /// Tüm veriyi tek işlemde değiştirir. Hata olursa önceki veri korunur.
  Future<void> replaceAll(Profile profile, List<Attempt> attempts) async {
    attempts.forEach(_ensureValid);
    await _db.transaction(() async {
      await _db.delete(_db.attempts).go();
      await _db.delete(_db.drafts).go();
      await _db.delete(_db.profiles).go();
      await _db.into(_db.profiles).insert(_profileCompanion(profile));
      for (final attempt in attempts) {
        await _db.into(_db.attempts).insert(_attemptCompanion(attempt));
      }
    });
  }

  void _ensureValid(Attempt attempt) {
    final issues = validateAttempt(attempt);
    if (issues.isNotEmpty) throw AttemptValidationException(issues);
  }

  ProfilesCompanion _profileCompanion(Profile profile) =>
      ProfilesCompanion.insert(
        id: _profileId,
        payload: jsonEncode(profile.toJson()),
      );

  AttemptsCompanion _attemptCompanion(Attempt attempt) {
    final json = attempt.toJson();
    return AttemptsCompanion.insert(
      id: attempt.id,
      kind: json['kind'] as String,
      exam: json['exam'] as String,
      track: Value(json['track'] as String?),
      date: attempt.date,
      createdAt: attempt.createdAt,
      updatedAt: attempt.updatedAt,
      payload: jsonEncode(json),
    );
  }

  Profile _decodeProfile(ProfileRow row) =>
      Profile.fromJson(jsonDecode(row.payload) as Map<String, dynamic>);

  Attempt _decodeAttempt(AttemptRow row) =>
      Attempt.fromJson(jsonDecode(row.payload) as Map<String, dynamic>);
}
