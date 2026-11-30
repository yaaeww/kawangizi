import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:kawangizi_mobile/features/auth/presentation/auth_controller.dart';
import 'package:kawangizi_mobile/features/auth/presentation/login_screen.dart';
import 'package:kawangizi_mobile/features/auth/presentation/welcome_screen.dart';
import 'package:kawangizi_mobile/features/shell/presentation/app_shell.dart';
import 'package:kawangizi_mobile/features/dashboard/presentation/dashboard_screen.dart';
import 'package:kawangizi_mobile/features/scanner/presentation/scanner_screen.dart';
import 'package:kawangizi_mobile/features/history/presentation/history_screen.dart';
import 'package:kawangizi_mobile/features/handover/presentation/handover_screen.dart';
import 'package:kawangizi_mobile/features/incident/presentation/incident_screen.dart';
import 'package:kawangizi_mobile/features/community/presentation/community_screen.dart';
import 'package:kawangizi_mobile/features/community/presentation/thread_detail_screen.dart';
import 'package:kawangizi_mobile/features/community/presentation/create_post_sheet.dart';
import 'package:kawangizi_mobile/features/profile/presentation/profile_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter(AuthController auth) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/welcome',
    refreshListenable: auth,
    routes: [
      GoRoute(
        path: '/welcome',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const LoginScreen(),
      ),
      // Validator shell routes (matching website /validator/*)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(
          navigationShell: navigationShell,
          auth: auth,
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/validator',
                builder: (_, __) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/validator/scan',
                builder: (_, __) => const ScannerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/validator/history',
                builder: (_, __) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/validator/komunitas',
                builder: (_, __) => const CommunityScreen(),
              ),
              GoRoute(
                path: '/validator/komunitas/thread/:id',
                builder: (context, state) => ThreadDetailScreen(
                  postId: state.pathParameters['id']!,
                ),
              ),
              GoRoute(
                path: '/validator/komunitas/create',
                builder: (context, _) => CreatePostSheet(
                  onClose: () => context.pop(),
                  onSubmit: () => context.pop(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/validator/profile',
                builder: (_, __) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/validator/handover',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const HandoverScreen(),
      ),
      GoRoute(
        path: '/validator/incidents',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, __) => const IncidentScreen(),
      ),
    ],
    redirect: (context, state) {
      final loading = auth.loading;
      final user = auth.user;
      final location = state.matchedLocation;

      if (loading) {
        return null; // show splash/loading
      }

      final isLoggedIn = user != null;
      final isAuthPage = location == '/welcome' || location == '/login';

      if (!isLoggedIn) {
        return isAuthPage ? null : '/welcome';
      }

      // Validator role
      if (isAuthPage || location == '/' || location.startsWith('/guest')) {
        return '/validator';
      }
      if (location == '/scanner' || location == '/scan') {
        return '/validator/scan';
      }
      if (location == '/history') {
        return '/validator/history';
      }
      if (location == '/community' || location == '/komunitas') {
        return '/validator/komunitas';
      }
      if (location == '/profile') {
        return '/validator/profile';
      }
      if (location == '/handover') {
        return '/validator/handover';
      }
      if (location == '/incident' || location == '/incidents') {
        return '/validator/incidents';
      }

      return null;
    },
  );
}
