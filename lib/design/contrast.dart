import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// İki renk arasındaki WCAG kontrast oranını döndürür.
double contrastRatio(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return (math.max(first, second) + 0.05) / (math.min(first, second) + 0.05);
}
