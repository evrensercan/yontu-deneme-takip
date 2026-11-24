import 'models.dart';
import 'net.dart';

/// Karşılaştırma için: kırpılmış, tek boşluklu, Türkçe küçük harf.
String normalizePublisher(String name) => name
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('I', 'ı')
    .replaceAll('İ', 'i')
    .toLowerCase();

/// Denemelerdeki yayınlar; liste yeniden eskiye sıralı varsayılır.
List<String> knownPublishers(List<Attempt> attempts) {
  final seen = <String>{};
  return [
    for (final attempt in attempts)
      if (attempt.publisher case final name?)
        if (name.trim().isNotEmpty && seen.add(normalizePublisher(name)))
          name.trim(),
  ];
}

class PublisherStat {
  const PublisherStat(this.name, this.count, this.avgNet);

  /// En yeni denemedeki yazım.
  final String name;
  final int count;
  final double avgNet;
}

/// Liste yeniden eskiye sıralı varsayılır. Ortalamaya göre azalan döner.
List<PublisherStat> buildPublisherStats(
  List<Attempt> attempts, {
  int minCount = 2,
}) {
  final names = <String, String>{};
  final nets = <String, List<double>>{};
  for (final attempt in attempts) {
    final name = attempt.publisher?.trim();
    if (name == null || name.isEmpty) continue;
    final key = normalizePublisher(name);
    names.putIfAbsent(key, () => name);
    nets.putIfAbsent(key, () => []).add(summarizeAttempt(attempt).total.net);
  }
  final stats = [
    for (final entry in nets.entries)
      if (entry.value.length >= minCount)
        PublisherStat(
          names[entry.key]!,
          entry.value.length,
          entry.value.reduce((a, b) => a + b) / entry.value.length,
        ),
  ]..sort((a, b) => b.avgNet.compareTo(a.avgNet));
  return stats;
}
