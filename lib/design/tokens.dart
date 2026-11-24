import 'package:flutter/painting.dart';

abstract final class AppColors {
  static const bg = Color(0xFFF3EBDC);
  static const surface = Color(0xFFFBF7EF);
  static const ink = Color(0xFF123B38);
  static const inkMuted = Color(0xFF566B68);
  static const primary = Color(0xFF0E5E5A);
  static const onPrimary = Color(0xFFFBF7EF);
  static const primarySoft = Color(0xFFD9E9E5);
  static const accent = Color(0xFFF2B544);
  static const onAccent = Color(0xFF123B38);
  static const onDarkMuted = Color(0xFFBCD3CF);
  static const darkTrack = Color(0xFF2E7A75);
  static const up = Color(0xFF276B2B);
  static const down = Color(0xFFAE3A0B);
  static const line = Color(0xFFE2D7C3);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadius {
  static const double control = 14;
  static const double card = 20;
}

abstract final class AppSizes {
  static const double minTouch = 48;
  static const double bodyText = 16;
}
