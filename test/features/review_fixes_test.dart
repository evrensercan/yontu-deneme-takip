import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/data/backup.dart';
import 'package:yks_deneme_takip/domain/analytics.dart';
import 'package:yks_deneme_takip/domain/compare.dart';
import 'package:yks_deneme_takip/domain/models.dart';

import '../data/data_fixtures.dart';
import 'app_test_helpers.dart';

Attempt withTurkce(
  Attempt a, {
  int correct = 30,
  int wrong = 2,
  int? q,
  List<TopicMiss> misses = const [],
}) => a.copyWith(
  results: [
    for (final r in a.results)
      r.subjectId == 'tyt.turkce'
          ? r.copyWith(
              correct: correct,
              wrong: wrong,
              questionCount: q,
              topicMisses: misses,
            )
          : r,
  ],
);

String backupJson(Attempt attempt, {Map<String, Object?> target = const {}}) {
  final json = BackupFile(
    app: backupAppId,
    backupVersion: currentBackupVersion,
    exportedAt: dataNow,
    catalogVersion: '2026.1',
    profile: sampleProfile,
    attempts: [attempt],
  ).toJson();
  (json['profile'] as Map<String, dynamic>)['targets'] = {
    'TYT': 90,
    'AYT': 60,
    ...target,
  };
  return jsonEncode(json);
}

void main() {
  testWidgets('katalogdan çıkmış konu sayacı azaltılıp kayıt açılır', (
    tester,
  ) async {
    final repo = memoryRepository();
    final attempt = withTurkce(
      attemptOn('old', '2026-11-20'),
      misses: const [TopicMiss(topicId: 'tyt.turkce.eski', wrong: 2, blank: 0)],
    );
    await tester.runAsync(() async {
      await repo.saveProfile(sampleProfile);
      await repo.saveAttempt(attempt);
    });
    await pumpApp(tester, repo);
    await tester.tap(find.text('Denemeler').last);
    await settle(tester);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    await tester.enterText(fieldIn('tyt.turkce-wrong'), '1');
    await tester.pump();
    await tapButton(tester, 'Devam');
    expect(filledButton(tester, 'Kaydet').onPressed, isNull);
    await tester.scrollUntilVisible(
      find.byTooltip('Bilinmeyen konu azalt'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bilinmeyen konu azalt'));
    await tester.pump();
    expect(filledButton(tester, 'Kaydet').onPressed, isNotNull);
    await disposeApp(tester, repo);
  });

  testWidgets('düzenleme taslağı saklanır, yeni deneme taslağını ezmez', (
    tester,
  ) async {
    final repo = memoryRepository();
    final attempt = withTurkce(attemptOn('old', '2026-11-20'));
    final newDraft = AttemptDraft(
      id: 'current',
      step: 2,
      editingAttemptId: null,
      attempt: attemptOn('yeni', '2026-11-24'),
      updatedAt: dataNow,
    );
    await tester.runAsync(() async {
      await repo.saveProfile(sampleProfile);
      await repo.saveAttempt(attempt);
      await repo.saveDraft(newDraft);
    });
    await pumpApp(tester, repo);
    await tester.tap(find.text('20 Kasım'));
    await settle(tester);
    await tapButton(tester, 'Düzenle');
    await tapButton(tester, 'Devam');
    await tester.enterText(fieldIn('tyt.turkce-correct'), '31');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);

    final edit = await tester.runAsync(() => repo.getEditDraft('old'));
    final current = await tester.runAsync(repo.getDraft);
    expect(edit!.attempt.results.first.correct, 31);
    expect(current!.attempt.id, 'yeni');
    await disposeApp(tester, repo);
  });

  test('bozuk içerikli yedekler reddedilir', () {
    final valid = withTurkce(attemptOn('a', '2026-11-20'));
    expect(parseBackup(backupJson(valid)), isA<BackupParseSuccess>());
    final empty = valid.copyWith(results: const []);
    expect(parseBackup(backupJson(empty)), isA<BackupParseFailure>());
    final dup = valid.copyWith(
      results: [valid.results.first, valid.results.first],
    );
    expect(parseBackup(backupJson(dup)), isA<BackupParseFailure>());
    expect(
      parseBackup(backupJson(valid, target: {'TYT': -5})),
      isA<BackupParseFailure>(),
    );
    expect(
      parseBackup(backupJson(valid, target: {'AYT': 81})),
      isA<BackupParseFailure>(),
    );
  });

  test('soru sayısı değişince ders istatistiği orana göre kıyaslar', () {
    final attempts = [
      withTurkce(attemptOn('a', '2026-11-01'), correct: 10, wrong: 0, q: 20),
      withTurkce(attemptOn('b', '2026-11-02'), correct: 20, wrong: 0, q: 40),
      withTurkce(attemptOn('c', '2026-11-03'), correct: 20, wrong: 0, q: 40),
    ];
    final stat = buildSubjectStats(attempts).first;
    expect(stat.change, closeTo(0, 0.001));
    expect(stat.avgNet, closeTo(20, 0.001));
  });

  test('soru sayısı değişen derste en çok yükselen hesaplanmaz', () {
    final before = withTurkce(
      attemptOn('a', '2026-11-01'),
      correct: 10,
      wrong: 0,
      q: 20,
    );
    final after = withTurkce(
      attemptOn('b', '2026-11-02'),
      correct: 20,
      wrong: 0,
      q: 40,
    );
    expect(compareAttempts(after, before).bestSubject, isNull);
  });
}
