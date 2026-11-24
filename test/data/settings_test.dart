import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/data/app_database.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';

import 'data_fixtures.dart';

void main() {
  test('ayar kaydedilip okunur ve izlenir', () async {
    final repo = memoryRepository();
    addTearDown(repo.close);
    expect(await repo.getSetting(settingLastBackupAt), isNull);
    await repo.setSetting(settingLastBackupAt, dataNow);
    expect(await repo.getSetting(settingLastBackupAt), dataNow);
    expect(await repo.watchSettings().first, {settingLastBackupAt: dataNow});
  });

  test('geri yükleme ayarları silmez', () async {
    final repo = memoryRepository();
    addTearDown(repo.close);
    await repo.setSetting(settingLastBackupAt, dataNow);
    await repo.replaceAll(sampleProfile, [attemptOn('a', '2026-11-20')]);
    expect(await repo.getSetting(settingLastBackupAt), dataNow);
  });

  test('eski sürüm veritabanı yükseltilince veriler korunur', () async {
    final directory = await Directory.systemTemp.createTemp('yks_v1');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/v1.sqlite');
    final v1 = NativeDatabase(
      file,
      setup: (db) {
        db.execute(
          'CREATE TABLE profiles (id TEXT NOT NULL PRIMARY KEY, payload TEXT NOT NULL);',
        );
        db.execute(
          'CREATE TABLE attempts (id TEXT NOT NULL PRIMARY KEY, kind TEXT NOT NULL, '
          'exam TEXT NOT NULL, track TEXT NULL, date TEXT NOT NULL, '
          'created_at TEXT NOT NULL, updated_at TEXT NOT NULL, payload TEXT NOT NULL);',
        );
        db.execute(
          'CREATE TABLE drafts (id TEXT NOT NULL PRIMARY KEY, payload TEXT NOT NULL);',
        );
        db.execute('PRAGMA user_version = 1;');
      },
    );
    final old = AppRepository(AppDatabase(v1));
    await old.saveProfile(sampleProfile);
    await old.close();

    final upgraded = AppRepository(AppDatabase(NativeDatabase(file)));
    addTearDown(upgraded.close);
    expect((await upgraded.getProfile())!.name, 'Deniz');
    await upgraded.setSetting(settingLastBackupAt, dataNow);
    expect(await upgraded.getSetting(settingLastBackupAt), dataNow);
  });
}
