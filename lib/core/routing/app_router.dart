import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/ai_intel/screens/ai_intel_hub_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_onboarding_screen.dart';
import '../../features/chat/screens/chat_room_screen.dart';
import '../../features/chat/screens/conversations_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/gamification/screens/leaderboard_screen.dart';
import '../../features/instructor/screens/instructor_console_screen.dart';
import '../../features/investigation/screens/incident_investigation_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../features/scenarios/screens/scenarios_alerts_screen.dart';
import '../../features/simulator/screens/attack_simulator_screen.dart';
import '../../features/video_call/screens/video_call_screen.dart';
import '../../models/alert_model.dart';
import '../../models/chat_models.dart';
import '../../models/scenario_model.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/main_shell_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authStateProvider);
  final userProfile = ref.watch(currentUserProfileProvider).value;

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isAuthRoute = loc == '/splash' ||
          loc == '/login' ||
          loc == '/register' ||
          loc == '/forgot-password';
      final isLoggedIn = authAsync.value != null;

      if (!isLoggedIn && !isAuthRoute && loc != '/settings') {
        return '/login';
      }
      if (isLoggedIn && (loc == '/login' || loc == '/register')) {
        return '/dashboard';
      }
      if (loc == '/instructor' &&
          userProfile != null &&
          !userProfile.isInstructor) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashOnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/leaderboard',
        builder: (context, state) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/instructor',
        builder: (context, state) => const InstructorConsoleScreen(),
      ),
      GoRoute(
        path: '/simulator',
        builder: (context, state) {
          final scenario = state.extra as AttackScenario;
          return AttackSimulatorScreen(scenario: scenario);
        },
      ),
      GoRoute(
        path: '/investigate',
        builder: (context, state) {
          final alert = state.extra as SecurityAlert;
          return IncidentInvestigationScreen(alert: alert);
        },
      ),
      GoRoute(
        path: '/chat-room',
        builder: (context, state) {
          final conv = state.extra as ConversationModel;
          return ChatRoomScreen(conversation: conv);
        },
      ),
      GoRoute(
        path: '/video-call',
        builder: (context, state) {
          final params = (state.extra as Map<String, dynamic>?) ?? {};
          return VideoCallScreen(params: params);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            MainShellScreen(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/scenarios',
                builder: (context, state) => const ScenariosAlertsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/intel',
                builder: (context, state) => const AiIntelHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chat',
                builder: (context, state) => const ConversationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
