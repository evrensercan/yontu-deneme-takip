import 'package:flutter/widgets.dart';

import '../tokens.dart';

/// Yontu logosu: kaba taş, yontulmuş blok ve kalem.
///
/// Çizim `assets/brand/yontu_c1.svg` ile aynı 1254 birimlik tuvali kullanır.
class YontuMark extends StatelessWidget {
  const YontuMark({super.key, required this.size, this.showBackground = true});

  final double size;

  /// Petrol yuvarlak kare zemini çizer; petrol bir kartın üstünde kapatılır.
  final bool showBackground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Yontu logosu',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: YontuMarkPainter(showBackground: showBackground),
      ),
    );
  }
}

class YontuMarkPainter extends CustomPainter {
  const YontuMarkPainter({this.showBackground = true});

  final bool showBackground;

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
    for (final (color, points) in _shapes) {
      canvas.drawPath(
        Path()..addPolygon(points, true),
        Paint()
          ..color = color
          ..isAntiAlias = true,
      );
    }
  }

  @override
  bool shouldRepaint(YontuMarkPainter old) =>
      old.showBackground != showBackground;
}
