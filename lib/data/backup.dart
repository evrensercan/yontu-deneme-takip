import 'dart:convert';

import '../catalog/catalog.dart';
import '../domain/models.dart';
import '../domain/validation.dart';
import 'app_repository.dart';

enum BackupFailure { invalidJson, wrongApp, newerVersion, invalidData }

class BackupPreview {
  const BackupPreview({
    required this.attemptCount,
    required this.firstDate,
    required this.lastDate,
  });

  final int attemptCount;
  final String? firstDate;
  final String? lastDate;
}

sealed class BackupParseResult {
  const BackupParseResult();
}

class BackupParseSuccess extends BackupParseResult {
  const BackupParseSuccess(this.backup, this.preview);

  final BackupFile backup;
  final BackupPreview preview;
}

class BackupParseFailure extends BackupParseResult {
  const BackupParseFailure(this.reason);

  final BackupFailure reason;
}

Future<BackupFile> createBackup(AppRepository repo, String now) async {
  final profile = await repo.getProfile();
  if (profile == null) {
    throw StateError('Profil olmadan yedek oluşturulamaz');
  }
  return BackupFile(
    app: backupAppId,
    backupVersion: currentBackupVersion,
    exportedAt: now,
    catalogVersion: appCatalog.version,
    profile: profile,
    attempts: await repo.listAttempts(),
  );
}

/// Dosyanın tamamını doğrular. Mevcut veriye dokunmaz.
BackupParseResult parseBackup(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return const BackupParseFailure(BackupFailure.invalidJson);
  }
  if (decoded is! Map<String, dynamic>) {
    return const BackupParseFailure(BackupFailure.invalidData);
  }
  if (decoded['app'] != backupAppId) {
    return const BackupParseFailure(BackupFailure.wrongApp);
  }
  final version = decoded['backupVersion'];
  if (version is int && version > currentBackupVersion) {
    return const BackupParseFailure(BackupFailure.newerVersion);
  }
  if (version != currentBackupVersion) {
    return const BackupParseFailure(BackupFailure.invalidData);
  }

  final BackupFile backup;
  try {
    backup = BackupFile.fromJson(decoded);
  } on FormatException {
    return const BackupParseFailure(BackupFailure.invalidData);
  }
  if (!_isConsistent(backup)) {
    return const BackupParseFailure(BackupFailure.invalidData);
  }

  final dates = backup.attempts.map((attempt) => attempt.date).toList()..sort();
  return BackupParseSuccess(
    backup,
    BackupPreview(
      attemptCount: backup.attempts.length,
      firstDate: dates.isEmpty ? null : dates.first,
      lastDate: dates.isEmpty ? null : dates.last,
    ),
  );
}

Future<void> restoreBackup(AppRepository repo, BackupFile backup) =>
    repo.replaceAll(backup.profile, backup.attempts);

bool _isConsistent(BackupFile backup) {
  final profile = backup.profile;
  if (profile.id != 'me' || profile.name.trim().isEmpty) return false;
  for (final exam in ExamType.values) {
    final target = profile.targets[exam]!;
    if (target < 1 || target > getMaxNet(exam, profile.track)) return false;
  }
  final ids = <String>{};
  for (final attempt in backup.attempts) {
    if (!ids.add(attempt.id)) return false;
    if (validateAttempt(attempt).isNotEmpty) return false;
    if (attempt.results.isEmpty) return false;
    final subjects = <String>{};
    for (final result in attempt.results) {
      if (!subjects.add(result.subjectId)) return false;
      if (result.questionCount < 1) return false;
    }
    final needsTrack =
        attempt.exam == ExamType.ayt && attempt.kind == AttemptKind.general;
    if (needsTrack && attempt.track == null) return false;
    if (attempt.exam == ExamType.tyt && attempt.track != null) return false;
  }
  return true;
}
