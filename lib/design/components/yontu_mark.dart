import 'package:flutter/widgets.dart';

import '../tokens.dart';

/// Yontu logosu: kaba taş, yontulmuş blok ve kalem.
///
/// Çizim `assets/brand/yontu_c1.svg` ile aynı 1254 birimlik tuvali kullanır.
class YontuMark extends StatelessWidget {
  const YontuMark({
    super.key,
    required this.size,
    this.showBackground = true,
    this.progress = 1,
  });

  final double size;

  /// Açılış animasyonu için; bkz. [YontuMarkPainter.progress].
  final double progress;

  /// Petrol yuvarlak kare zemini çizer; petrol bir kartın üstünde kapatılır.
  final bool showBackground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Yontu logosu',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: YontuMarkPainter(
          showBackground: showBackground,
          progress: progress,
        ),
      ),
    );
  }
}

class YontuMarkPainter extends CustomPainter {
  const YontuMarkPainter({this.showBackground = true, this.progress = 1});

  final bool showBackground;

  /// 0: parçalar görünmez, 1: logo tam. Taş, blok ve kalem sırayla
  /// aşağıdan yükselerek belirir.
  final double progress;

  // Parça başlangıç indeksleri: taş 0-4, blok 5-7, kalem 8-...
  static const int _blockStart = 5;
  static const int _pencilStart = 8;
  static const List<(double, double)> _windows = [
    (0, 0.45),
    (0.2, 0.65),
    (0.4, 0.85),
  ];

  static const double canvasSize = 1254;
  static const Offset _artOffset = Offset(4, 22);

  static const List<(Color, List<Offset>)> _shapes = [
    // Kaba taş
    (
      Color(0xFFDCCAAE),
      [
        Offset(255, 970),
        Offset(262, 800),
        Offset(300, 688),
        Offset(395, 635),
        Offset(437, 660),
        Offset(470, 718),
        Offset(470, 970),
      ],
    ),
    (Color(0xFFCDB797), [Offset(300, 688), Offset(322, 745), Offset(266, 795)]),
    (
      Color(0xFFCDB797),
      [
        Offset(322, 745),
        Offset(395, 775),
        Offset(428, 830),
        Offset(372, 905),
        Offset(335, 885),
        Offset(300, 890),
        Offset(340, 820),
      ],
    ),
    (
      Color(0xFFD3BFA1),
      [
        Offset(255, 970),
        Offset(260, 918),
        Offset(335, 885),
        Offset(372, 905),
        Offset(395, 970),
      ],
    ),
    (
      Color(0xFFAE957A),
      [
        Offset(395, 635),
        Offset(437, 660),
        Offset(470, 718),
        Offset(470, 970),
        Offset(395, 970),
        Offset(372, 905),
        Offset(428, 830),
        Offset(395, 775),
      ],
    ),
    // Yontulmuş blok
    (
      Color(0xFFD9C2A4),
      [
        Offset(527, 970),
        Offset(527, 632),
        Offset(540, 582),
        Offset(708, 505),
        Offset(740, 560),
        Offset(740, 970),
      ],
    ),
    (
      Color(0xFFF5E5CB),
      [Offset(527, 970), Offset(527, 632), Offset(655, 600), Offset(655, 970)],
    ),
    (
      Color(0xFFFBF1DF),
      [Offset(527, 632), Offset(540, 582), Offset(708, 505), Offset(655, 600)],
    ),
    // Kalem gövdesi
    (
      Color(0xFFDB8A22),
      [Offset(804, 437), Offset(992, 437), Offset(992, 970), Offset(804, 970)],
    ),
    (
      Color(0xFFEBA02E),
      [Offset(804, 437), Offset(950, 437), Offset(950, 970), Offset(804, 970)],
    ),
    (
      Color(0xFFF7B84A),
      [Offset(804, 437), Offset(897, 437), Offset(897, 970), Offset(804, 970)],
    ),
    // Yontulmuş uç
    (
      Color(0xFFEFD3A6),
      [
        Offset(804, 440),
        Offset(855, 333),
        Offset(940, 333),
        Offset(992, 440),
        Offset(948, 462),
        Offset(897, 437),
        Offset(853, 462),
      ],
    ),
    (
      Color(0xFFF7E6C8),
      [
        Offset(804, 440),
        Offset(855, 333),
        Offset(897, 333),
        Offset(897, 437),
        Offset(853, 462),
      ],
    ),
    // Grafit
    (AppColors.ink, [Offset(897, 240), Offset(855, 333), Offset(940, 333)]),
    (Color(0xFF1A4A47), [Offset(897, 240), Offset(855, 333), Offset(897, 333)]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / canvasSize, size.height / canvasSize);
    if (showBackground) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, canvasSize, canvasSize),
          const Radius.circular(280),
        ),
        Paint()..color = AppColors.primary,
      );
    }
    canvas.translate(_artOffset.dx, _artOffset.dy);
    for (var i = 0; i < _shapes.length; i++) {
      final (color, points) = _shapes[i];
      final group = i < _blockStart ? 0 : (i < _pencilStart ? 1 : 2);
      final t = _groupProgress(group);
      if (t <= 0) continue;
      canvas.save();
      canvas.translate(0, (1 - t) * 160);
      canvas.drawPath(
        Path()..addPolygon(points, true),
        Paint()
          ..color = color.withValues(alpha: color.a * t)
          ..isAntiAlias = true,
      );
      canvas.restore();
    }
  }

  double _groupProgress(int group) {
    if (progress >= 1) return 1;
    final (start, end) = _windows[group];
    final raw = ((progress - start) / (end - start)).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(raw);
  }

  @override
  bool shouldRepaint(YontuMarkPainter old) =>
      old.showBackground != showBackground || old.progress != progress;
}
