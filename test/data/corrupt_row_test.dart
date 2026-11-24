import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/data/app_database.dart';
import 'package:yks_deneme_takip/data/app_repository.dart';

import 'data_fixtures.dart';

void main() {
  test('bozuk tek kayıt diğer denemelerin listelenmesini engellemez', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = AppRepository(db);
    addTearDown(repo.close);
    await repo.saveAttempt(attemptOn('saglam', '2026-11-20'));
    await db
        .into(db.attempts)
        .insert(
          AttemptsCompanion.insert(
            id: 'bozuk',
            kind: 'general',
            exam: 'TYT',
            date: '2026-11-21',
            createdAt: dataNow,
            updatedAt: dataNow,
            payload: '{bozuk',
          ),
        );
    expect((await repo.listAttempts()).single.id, 'saglam');
    expect((await repo.watchAttempts().first).single.id, 'saglam');
  });
}
