import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../home/home_screen.dart';
import '../lesson/lesson_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../onboarding/placement_test_screen.dart';
import '../parent/parent_panel_screen.dart';
import '../review/srs_review_screen.dart';
import '../state/app_controller.dart';

GoRouter buildAppRouter(AppController controller) {
  return GoRouter(
    initialLocation: controller.hasProfile ? '/home' : '/onboarding',
    refreshListenable: controller,
    redirect: (BuildContext context, GoRouterState state) {
      if (controller.isLoading) return null;
      final goingToOnboarding = state.matchedLocation == '/onboarding';
      if (!controller.hasProfile && !goingToOnboarding) {
        return '/onboarding';
      }
      if (controller.hasProfile && goingToOnboarding) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/placement',
        builder: (context, state) => const PlacementTestScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/lesson/:lessonId',
        builder: (context, state) {
          final lessonId = state.pathParameters['lessonId']!;
          return LessonScreen(lessonId: lessonId);
        },
      ),
      GoRoute(
        path: '/review',
        builder: (context, state) => const SrsReviewScreen(),
      ),
      GoRoute(
        path: '/parent',
        builder: (context, state) => const ParentPanelScreen(),
      ),
    ],
  );
}
