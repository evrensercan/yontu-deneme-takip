import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// Yayın sürümünde çizim hatası olursa gri kutu yerine görünen sade mesaj.
class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: AppColors.bg,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Text(
            'Bu bölüm gösterilemedi. Uygulamayı kapatıp yeniden açmayı dene.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.ink, fontSize: 16),
          ),
        ),
      ),
    ),
  );
}
