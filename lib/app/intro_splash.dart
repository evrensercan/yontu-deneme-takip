import 'package:flutter/widgets.dart';

import '../design/components/yontu_mark.dart';
import '../design/tokens.dart';
import 'brand.dart';

/// Açılışta uygulamanın üstünde kısa logo animasyonu oynatır.
///
/// Uygulama altta yüklenmeye devam eder; animasyon bitince katman söner
/// ve ağaçtan çıkar. Sistemde animasyonlar kapalıysa hiç gösterilmez.
class IntroSplash extends StatefulWidget {
  const IntroSplash({super.key, required this.child});

  final Widget child;

  @override
  State<IntroSplash> createState() => _IntroSplashState();
}

class _IntroSplashState extends State<IntroSplash>
    with TickerProviderStateMixin {
  late final AnimationController _build;
  late final AnimationController _fade;
  bool _done = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _build = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _done = true;
      return;
    }
    _build.forward().whenComplete(() {
      if (!mounted) return;
      _fade.forward().whenComplete(() {
        if (mounted) setState(() => _done = true);
      });
    });
  }

  @override
  void dispose() {
    _build.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        FadeTransition(
          opacity: ReverseAnimation(_fade),
          child: ColoredBox(
            color: AppColors.primary,
            child: AnimatedBuilder(
              animation: _build,
              builder: (context, _) {
                final progress = _build.value;
                final textOpacity = ((progress - 0.8) / 0.2).clamp(0.0, 1.0);
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    YontuMark(
                      size: 160,
                      showBackground: false,
                      progress: progress,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Opacity(
                      opacity: textOpacity,
                      child: const DefaultTextStyle(
                        style: TextStyle(
                          color: AppColors.bg,
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          decoration: TextDecoration.none,
                        ),
                        child: Text(appBrandName),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
