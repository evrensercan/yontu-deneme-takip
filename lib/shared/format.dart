import 'package:intl/intl.dart';

final NumberFormat _netFormat = NumberFormat('0.##', 'tr_TR');

const String _upperLetters = 'ABCÇDEFGĞHIİJKLMNOÖPQRSŞTUÜVWXYZ';
const String _lowerLetters = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

String formatNet(double value) => _netFormat.format(value);

String formatDelta(double? value) {
  if (value == null) return '—';
  if (value == 0) return '0';
  final magnitude = _netFormat.format(value.abs());
  return value > 0 ? '+$magnitude' : '−$magnitude';
}

/// Türkçe alfabe sırasına göre, büyük/küçük harf ayırmadan karşılaştırır.
int compareTr(String a, String b) {
  final length = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < length; i++) {
    final difference = _rank(a[i]) - _rank(b[i]);
    if (difference != 0) return difference;
  }
  return a.length - b.length;
}

int _rank(String character) {
  final upperIndex = _upperLetters.indexOf(character);
  final lower = upperIndex >= 0 ? _lowerLetters[upperIndex] : character;
  final rank = _lowerLetters.indexOf(lower);
  return rank >= 0 ? rank : character.codeUnitAt(0) - 0x10000;
}
