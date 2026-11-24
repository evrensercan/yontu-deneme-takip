import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../design/components/empty_state_view.dart';
import '../design/tokens.dart';
import '../features/analysis/analysis_page.dart';
import '../features/attempts/attempt_detail_page.dart';
import '../features/attempts/attempts_page.dart';
import '../features/entry/entry_flow_page.dart';
import '../features/home/home_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/profile/profile_page.dart';
import '../features/share/share_page.dart';
import 'app_shell.dart';
import 'profile_controller.dart';

GoRouter buildAppRouter(ProfileController controller) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: controller,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (controller.loading || controller.hasError) {
        return location == AppRoutes.loading ? null : AppRoutes.loading;
      }
      if (controller.profile == null) {
        return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }
      if (location == AppRoutes.onboarding || location == AppRoutes.loading) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.loading,
        builder: (context, state) => const _StartupPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.entry,
        pageBuilder: (context, state) => MaterialPage<int>(
          key: state.pageKey,
          fullscreenDialog: true,
          child: EntryFlowPage(
            editAttemptId: state.uri.queryParameters['duzenle'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '${AppRoutes.attempts}/:id',
        builder: (context, state) =>
            AttemptDetailPage(attemptId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '${AppRoutes.attempts}/:id/paylas',
        builder: (context, state) =>
            SharePage(attemptId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.attempts,
                builder: (context, state) => const AttemptsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.analysis,
                builder: (context, state) => const AnalysisPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _StartupPage extends StatelessWidget {
  const _StartupPage();

  @override
  Widget build(BuildContext context) {
    final hasError = context.select<ProfileController, bool>(
      (controller) => controller.hasError,
    );
    return Scaffold(
      body: Center(
        child: hasError
            ? const EmptyStateView(
                icon: Icons.error_outline_rounded,
                title: 'Veriler açılamadı',
                body: 'Uygulamayı kapatıp yeniden açmayı dene.',
              )
            : const CircularProgressIndicator(color: AppColors.ink),
      ),
    );
  }
}
