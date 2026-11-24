import '../shared/dates.dart';

/// ÖSYM'nin açıkladığı 2027 YKS ilk oturum günü (TYT).
const String yksDate = '2027-06-19';

/// Ana sayfadaki geri sayım. Sınav geçtiyse null.
String? countdownText(String today) {
  final days = daysBetween(today, yksDate);
  if (days < 0) return null;
  if (days == 0) return 'YKS bugün, başarılar!';
  return "YKS'ye $days gün";
}
