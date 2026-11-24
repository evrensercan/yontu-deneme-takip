import 'package:flutter_test/flutter_test.dart';
import 'package:yks_deneme_takip/domain/models.dart';
import 'package:yks_deneme_takip/domain/publishers.dart';

import '../data/data_fixtures.dart';

Attempt withNet(String id, String date, String? publisher, int correct) {
  final a = attemptOn(id, date).copyWith(publisher: publisher);
  return a.copyWith(
    results: [
      for (final r in a.results)
        r.subjectId == 'tyt.turkce' ? r.copyWith(correct: correct) : r,
    ],
  );
}

void main() {
  test('yayın adı büyük harf, boşluk ve Türkçe harf farkını yok sayar', () {
    expect(normalizePublisher(' 3D  Yayınları '), '3d yayınları');
    expect(normalizePublisher('IŞIK'), normalizePublisher('ışık'));
    expect(normalizePublisher('İnci'), 'inci');
  });

  test('bilinen yayınlar en yeni yazımla, yeniden eskiye, tekil gelir', () {
    final attempts = [
      withNet('c', '2026-11-20', '3D Yayınları', 10),
      withNet('b', '2026-11-10', 'Limit', 10),
      withNet('a', '2026-11-01', '3d yayınları', 10),
      withNet('x', '2026-10-01', null, 10),
    ];
    expect(knownPublishers(attempts), ['3D Yayınları', 'Limit']);
  });

  test(
    'yayın istatistiği iki ve üstü denemeyi gruplar, ortalamaya göre dizer',
    () {
      final attempts = [
        withNet('d', '2026-11-25', 'Limit', 30),
        withNet('c', '2026-11-20', '3D Yayınları', 20),
        withNet('b', '2026-11-10', 'limit ', 34),
        withNet('a', '2026-11-01', '3d yayınları', 24),
        withNet('t', '2026-10-15', 'Tek', 40),
        withNet('n', '2026-10-01', null, 40),
      ];
      final stats = buildPublisherStats(attempts);
      expect(stats.map((s) => s.name), ['Limit', '3D Yayınları']);
      expect(stats.first.count, 2);
      expect(stats.first.avgNet, 32);
      expect(stats.last.avgNet, 22);
    },
  );
}
