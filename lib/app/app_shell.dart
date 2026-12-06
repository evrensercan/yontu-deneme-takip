import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design/components/app_bottom_nav.dart';
import '../features/hints/hint_anchor.dart';
import '../features/hints/hints_controller.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const loading = '/yukleniyor';
  static const onboarding = '/kurulum';
  static const entry = '/ekle';
  static const attempts = '/denemeler';
  static const analysis = '/analiz';
  static const profile = '/profil';

  static String attemptDetail(String id) => '$attempts/$id';
  static String share(String id) => '$attempts/$id/paylas';
}

/// Deneme akışını açar ve sonuç ekranından istenen sekmeye geçer.
Future<void> openEntryFlow(
  BuildContext context, {
  String? editAttemptId,
}) async {
  final location = editAttemptId == null
      ? AppRoutes.entry
      : '${AppRoutes.entry}?duzenle=$editAttemptId';
  final router = GoRouter.of(context);
  final tab = await router.push<int>(location);
  if (tab == null) return;
  router.go(tab == 2 ? AppRoutes.analysis : AppRoutes.home);
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) navigationShell.goBranch(0);
      },
      child: Scaffold(
        body: SafeArea(bottom: false, child: navigationShell),
        bottomNavigationBar: AppBottomNav(
          items: const [
            AppNavItem('Ana Sayfa', Icons.home_outlined, Icons.home_rounded),
            AppNavItem(
              'Denemeler',
              Icons.history_rounded,
              Icons.history_rounded,
            ),
            AppNavItem(
              'Analiz',
              Icons.insights_outlined,
              Icons.insights_rounded,
            ),
          ],
          currentIndex: navigationShell.currentIndex,
          onSelect: navigationShell.goBranch,
          onAdd: () => openEntryFlow(context),
          // + ipucu yalnızca Ana Sayfa sekmesinde gösterilir.
          addButtonBuilder: navigationShell.currentIndex == 0
              ? (button) => HintAnchor(
                  id: HintId.homeAdd,
                  alignEnd: true,
                  child: button,
                )
              : null,
        ),
      ),
    );
  }
}
