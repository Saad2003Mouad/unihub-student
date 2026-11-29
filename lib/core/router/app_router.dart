import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/announcements/presentation/announcements_screen.dart';
import '../../features/assignments/presentation/assignments_screen.dart';
import '../../features/attendance/presentation/attendance_screen.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/excuses/presentation/excuses_screen.dart';
import '../../features/grades/presentation/grades_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/qa/presentation/qa_evaluations_screen.dart';
import '../../features/qr_scanner/presentation/qr_scanner_screen.dart';
import '../../features/study_plan/presentation/study_plan_screen.dart';
import '../../features/student/domain/student_models.dart';
import '../../features/timetable/presentation/timetable_screen.dart';
import '../../features/understanding/presentation/understanding_screen.dart';
import '../../shared/widgets/main_shell.dart';
import '../providers/auth_provider.dart';

class _AuthRouterRefreshNotifier extends ChangeNotifier {
  _AuthRouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final loc = state.matchedLocation;

      if (authState.status == AuthStatus.initializing) {
        return loc == '/splash' ? null : '/splash';
      }

      if (authState.status == AuthStatus.unauthenticated) {
        if (loc == '/login' || loc == '/forgot-password') return null;
        return '/login';
      }

      if (authState.status == AuthStatus.mustChangePassword) {
        return loc == '/change-password' ? null : '/change-password';
      }

      // authenticated
      if (loc == '/splash' || loc == '/login' || loc == '/forgot-password') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const _SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (_, state) {
          final isVoluntary = state.uri.queryParameters['optional'] == '1';
          return ChangePasswordScreen(isForced: !isVoluntary);
        },
      ),
      GoRoute(
        path: '/qr-scan',
        builder: (_, state) => QrScannerScreen(
          lecture: state.extra is TodayLecture ? state.extra as TodayLecture : null,
        ),
      ),
      GoRoute(
        path: '/attendance',
        builder: (_, _) => const AttendanceScreen(),
      ),
      GoRoute(
        path: '/grades',
        builder: (_, _) => const GradesScreen(),
      ),
      GoRoute(
        path: '/excuses',
        builder: (_, _) => const ExcusesScreen(),
      ),
      GoRoute(
        path: '/announcements',
        builder: (_, _) => const AnnouncementsScreen(),
      ),
      GoRoute(
        path: '/study-plan',
        builder: (_, _) => const StudyPlanScreen(),
      ),
      GoRoute(
        path: '/understanding',
        builder: (_, _) => const UnderstandingScreen(),
      ),
      GoRoute(
        path: '/qa',
        builder: (_, _) => const QaEvaluationsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const ProfileScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/timetable',
                builder: (_, _) => const TimetableScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/assignments',
                builder: (_, _) => const AssignmentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (_, _) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset('assets/images/logo.png', width: 92, height: 92),
            ),
            const SizedBox(height: 18),
            Text(
              'UniHub Student',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.6),
            ),
          ],
        ),
      ),
    );
  }
}
