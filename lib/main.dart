import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'firebase_options.dart';
import 'models/app_models.dart';
import 'providers.dart';
import 'screens/ai_intel_screen.dart';
import 'screens/auth_screens.dart';
import 'screens/soc_screens.dart';
import 'screens/social_screens.dart';
import 'screens/workflow_screens.dart';
import 'services/firebase_services.dart';
import 'widgets/app_core.dart';
import 'widgets/ui_widgets.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authStateProvider);
  final user = ref.watch(currentUserProfileProvider).value;

  return GoRouter(
    initialLocation: '/splash',
    redirect: (_, state) {
      final loc = state.matchedLocation;
      final isAuth = const ['/splash', '/login', '/register', '/forgot-password'].contains(loc);
      final loggedIn = auth.value != null;
      if (!loggedIn && !isAuth && loc != '/settings') return '/login';
      if (loggedIn && (loc == '/login' || loc == '/register')) return '/dashboard';
      if (loc == '/instructor' && user != null && !user.isInstructor) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashOnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/leaderboard', builder: (_, _) => const LeaderboardScreen()),
      GoRoute(path: '/instructor', builder: (_, _) => const InstructorConsoleScreen()),
      GoRoute(path: '/simulator', builder: (_, s) => AttackSimulatorScreen(scenario: s.extra as AttackScenario)),
      GoRoute(path: '/investigate', builder: (_, s) => IncidentInvestigationScreen(alert: s.extra as SecurityAlert)),
      GoRoute(path: '/chat-room', builder: (_, s) => ChatRoomScreen(conversation: s.extra as ConversationModel)),
      GoRoute(path: '/video-call', builder: (_, s) => VideoCallScreen(params: (s.extra as Map<String, dynamic>?) ?? {})),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShellScreen(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/scenarios', builder: (_, _) => const ScenariosAlertsScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/intel', builder: (_, _) => const AiIntelHubScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/chat', builder: (_, _) => const ConversationsScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())]),
        ],
      ),
    ],
  );
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED);
    firebaseReady = true;
  } catch (_) {}

  final notifications = NotificationService();
  try {
    await notifications.init();
    if (firebaseReady) await notifications.registerPushNotifications();
  } catch (_) {}

  final container = ProviderContainer();
  container.read(firebaseReadyProvider.notifier).markReady(firebaseReady);
  runApp(UncontrolledProviderScope(container: container, child: const CyberLabApp()));
}

class CyberLabApp extends ConsumerWidget {
  const CyberLabApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'Smart CYBERLAB',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        routerConfig: ref.watch(appRouterProvider),
      );
}
