import 'models.dart';

String errorTypeName(ErrorType type) => switch (type) {
  ErrorType.knowledge => 'Bilgi eksiği',
  ErrorType.attention => 'Dikkat hatası',
  ErrorType.calculation => 'İşlem hatası',
  ErrorType.time => 'Süre yetmedi',
};

/// En sık görülen hata türü için kısa öneri.
String errorTypeAdvice(ErrorType type) => switch (type) {
  ErrorType.knowledge =>
    'Hatalarının çoğu bilgi eksiğinden. Öncelikli konuları tekrar et.',
  ErrorType.attention =>
    'Hatalarının çoğu dikkat hatası. Soruyu sonuna kadar oku, işaretlemeden '
        'önce şıkları kontrol et.',
  ErrorType.calculation =>
    'Hatalarının çoğu işlem hatası. Konu çalışmaktan çok soru pratiği yap.',
  ErrorType.time =>
    'Hatalarının çoğu süreden. Süre tutarak çöz, takıldığın soruyu geç.',
};

class ErrorTypeShare {
  const ErrorTypeShare(this.type, this.count, this.share);

  final ErrorType type;
  final int count;

  /// 0-1 arası pay.
  final double share;
}

/// Sıfır olmayan türler, çoktan aza. Toplam yoksa boş liste.
List<ErrorTypeShare> buildErrorTypeShares(
  List<Attempt> attempts, {
  String? subjectId,
}) {
  final counts = <ErrorType, int>{};
  for (final attempt in attempts) {
    for (final result in attempt.results) {
      if (subjectId != null && result.subjectId != subjectId) continue;
      // Eski ders sebepleri ve konu sebepleri birlikte sayılır.
      void add(Map<ErrorType, int> types) => types.forEach((type, count) {
        if (count > 0) counts[type] = (counts[type] ?? 0) + count;
      });
      add(result.errorTypes);
      for (final miss in result.topicMisses) {
        add(miss.errorTypes);
      }
    }
  }
  final total = counts.values.fold(0, (sum, v) => sum + v);
  if (total == 0) return const [];
  return [
    for (final type in ErrorType.values)
      if (counts[type] case final count?)
        ErrorTypeShare(type, count, count / total),
  ]..sort((a, b) => b.count.compareTo(a.count));
}
