import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load optional local .env file without crashing if omitted.
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Enable Firestore offline persistence (Bonus #3).
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    firebaseReady = true;
  } catch (_) {
    firebaseReady = false;
  }

  final notifications = NotificationService();
  try {
    await notifications.init();
    if (firebaseReady) {
      await notifications.registerPushNotifications();
    }
  } catch (_) {}

  final container = ProviderContainer();
  container.read(firebaseReadyProvider.notifier).markReady(firebaseReady);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CyberLabApp(),
    ),
  );
}

class CyberLabApp extends ConsumerWidget {
  const CyberLabApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Smart CYBERLAB',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: router,
    );
  }
}
