import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/tokens.dart';
import 'hints_controller.dart';

/// [child]'ı hedef alan, ilk ziyarette bir kez çıkan ipucu baloncuğu.
///
/// Baloncuk arkadaki ekranı engellemez; yalnızca sayfa görünürken çıkar.
class HintAnchor extends StatefulWidget {
  const HintAnchor({
    super.key,
    required this.id,
    required this.child,
    this.alignEnd = false,
  });

  final HintId id;
  final Widget child;

  /// Baloncuğu hedefin sağ kenarına hizalar (ör. alt menüdeki + butonu).
  final bool alignEnd;

  @override
  State<HintAnchor> createState() => _HintAnchorState();
}

class _HintAnchorState extends State<HintAnchor> {
  static const double _gap = 10;
  static const double _margin = 16;
  static const double _arrow = 8;

  final LayerLink _link = LayerLink();
  final OverlayPortalController _portal = OverlayPortalController();
  HintsController? _controller;
  ScrollPosition? _scroll;

  // Yerleşim; hedefin konumu bilindikten sonra hesaplanır.
  bool _measured = false;
  bool _above = false;
  double _dx = 0;
  double _arrowX = 0;
  double _width = 300;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller = context.watch<HintsController?>();
    // Klavye açılınca da yeniden yerleşsin.
    MediaQuery.viewInsetsOf(context);
    final scroll = Scrollable.maybeOf(context)?.position;
    if (!identical(scroll, _scroll)) {
      _scroll?.removeListener(_onScroll);
      _scroll = scroll?..addListener(_onScroll);
    }
    _sync();
  }

  bool _remeasureScheduled = false;

  // Kaydırma bildirimi yerleşimden önce gelir; ölçüm kare sonuna ertelenir.
  void _onScroll() {
    if (!_portal.isShowing || _remeasureScheduled) return;
    _remeasureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _remeasureScheduled = false;
      if (mounted && _portal.isShowing) _measure();
    });
  }

  @override
  void didUpdateWidget(HintAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _scroll?.removeListener(_onScroll);
    _controller?.release(widget.id, this);
    super.dispose();
  }

  bool get _visible {
    final controller = _controller;
    if (controller == null || !controller.shouldShow(widget.id)) return false;
    if (!TickerMode.valuesOf(context).enabled) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    return controller.claim(widget.id, this);
  }

  void _sync() {
    final show = _visible;
    if (!show) _controller?.release(widget.id, this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (show) {
        _measure();
        if (!_portal.isShowing) {
          _portal.show();
          _controller?.markShown(widget.id);
        }
      } else if (_portal.isShowing) {
        _portal.hide();
      }
    });
  }

  void _measure() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final screen = MediaQuery.sizeOf(context);
    final origin = box.localToGlobal(Offset.zero);
    final width = math.min(screen.width - _margin * 2, 300.0);
    final desiredLeft = widget.alignEnd
        ? origin.dx + box.size.width - width
        : origin.dx;
    final left = desiredLeft.clamp(_margin, screen.width - _margin - width);
    final centerX = origin.dx + box.size.width / 2;
    setState(() {
      _measured = true;
      _width = width;
      _above = origin.dy + box.size.height / 2 > screen.height / 2;
      _dx = left - origin.dx;
      _arrowX = (centerX - left).clamp(_arrow * 2, width - _arrow * 2);
    });
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) {
        if (!_measured) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.topLeft,
          child: CompositedTransformFollower(
            link: _link,
            showWhenUnlinked: false,
            targetAnchor: _above ? Alignment.topLeft : Alignment.bottomLeft,
            followerAnchor: _above ? Alignment.bottomLeft : Alignment.topLeft,
            offset: Offset(_dx, _above ? -_gap : _gap),
            child: SizedBox(width: _width, child: _bubble(context)),
          ),
        );
      },
      child: CompositedTransformTarget(link: _link, child: widget.child),
    );
  }

  Widget _bubble(BuildContext context) {
    final controller = _controller!;
    final arrow = Padding(
      padding: EdgeInsets.only(left: _arrowX - _arrow),
      child: CustomPaint(
        size: const Size(_arrow * 2, _arrow),
        painter: _ArrowPainter(pointsUp: !_above),
      ),
    );
    final card = Material(
      color: AppColors.ink,
      elevation: 6,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                hintMessages[widget.id]!,
                style: const TextStyle(
                  color: AppColors.onPrimary,
                  fontSize: 15,
                  height: 1.35,
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: controller.disableAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onDarkMuted,
                  ),
                  child: const Text('İpuçlarını kapat'),
                ),
                TextButton(
                  onPressed: () => controller.dismiss(widget.id),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  child: const Text('Tamam'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _above ? [card, arrow] : [arrow, card],
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.pointsUp});

  final bool pointsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final path = pointsUp
        ? (Path()
            ..moveTo(0, size.height)
            ..lineTo(size.width / 2, 0)
            ..lineTo(size.width, size.height))
        : (Path()
            ..moveTo(0, 0)
            ..lineTo(size.width / 2, size.height)
            ..lineTo(size.width, 0));
    canvas.drawPath(path..close(), Paint()..color = AppColors.ink);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.pointsUp != pointsUp;
}
