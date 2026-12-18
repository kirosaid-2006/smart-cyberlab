import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'models/app_models.dart';
import 'services/ai_api_services.dart';
import 'services/comms_services.dart';
import 'services/firebase_services.dart';
import 'widgets/app_core.dart';

// --- Core & Services ---
final firebaseReadyProvider = NotifierProvider<FirebaseReadyNotifier, bool>(FirebaseReadyNotifier.new);

class FirebaseReadyNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void markReady(bool v) => state = v;
}

final isOfflineProvider = StreamProvider<bool>((ref) async* {
  final c = Connectivity();
  yield (await c.checkConnectivity()).every((r) => r == ConnectivityResult.none);
  await for (final r in c.onConnectivityChanged) {
    yield r.every((x) => x == ConnectivityResult.none);
  }
});

final secureKeyServiceProvider = Provider((_) => SecureKeyService());
final authServiceProvider = Provider((_) => AuthService());
final userServiceProvider = Provider((_) => UserService());
final socServiceProvider = Provider((_) => SocFirestoreService());
final chatServiceProvider = Provider((_) => ChatService());
final webrtcServiceProvider = Provider((_) => WebRtcService());
final ocrServiceProvider = Provider((_) => OcrService());
final notificationServiceProvider = Provider((_) => NotificationService());
final geminiServiceProvider = Provider((ref) => GeminiService(keyService: ref.watch(secureKeyServiceProvider)));
final nvdApiServiceProvider = Provider((ref) => NvdApiService(keyService: ref.watch(secureKeyServiceProvider)));
final tfliteServiceProvider = Provider((ref) {
  final s = TfliteService();
  ref.onDispose(s.dispose);
  return s;
});

// --- Auth Streams & Actions ---
final authStateProvider = StreamProvider<User?>((ref) =>
    ref.watch(firebaseReadyProvider) ? ref.watch(authServiceProvider).authStateChanges : Stream.value(null));

final currentUserProfileProvider = StreamProvider<UserModel?>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  return (ref.watch(firebaseReadyProvider) && uid != null)
      ? ref.watch(userServiceProvider).watchUserProfile(uid)
      : Stream.value(null);
});

class AuthActionState {
  final bool isLoading;
  final String? error;
  const AuthActionState({this.isLoading = false, this.error});
}

final authActionProvider = NotifierProvider<AuthActionNotifier, AuthActionState>(AuthActionNotifier.new);

class AuthActionNotifier extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  Future<bool> _run(Future<void> Function() task) async {
    state = const AuthActionState(isLoading: true);
    try {
      await task();
      state = const AuthActionState();
      return true;
    } catch (e) {
      state = AuthActionState(error: AppFailure.fromException(e).message);
      return false;
    }
  }

  Future<bool> signIn(String email, String password) =>
      _run(() => ref.read(authServiceProvider).signIn(email, password));

  Future<bool> register(String name, String email, String password, UserRole role) => _run(() async {
        final cred = await ref.read(authServiceProvider).register(email, password, name);
        final uid = cred.user?.uid;
        if (uid != null) {
          await ref.read(userServiceProvider).createUserProfile(
                UserModel(uid: uid, fullName: name.trim(), email: email.trim(), role: role, createdAt: DateTime.now()),
              );
        }
      });

  Future<bool> resetPassword(String email) =>
      _run(() => ref.read(authServiceProvider).sendPasswordResetEmail(email));

  Future<void> signOut() async {
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (uid != null) await ref.read(userServiceProvider).updateOnline(uid, false);
    await ref.read(authServiceProvider).signOut();
  }

  void clearError() => state = const AuthActionState();
}

// --- SOC Data & Attack Simulator ---
final scenariosProvider = StreamProvider<List<AttackScenario>>((ref) =>
    ref.watch(firebaseReadyProvider) ? ref.watch(socServiceProvider).watchScenarios() : Stream.value(ScenarioBank.defaultScenarios));

final userAlertsProvider = StreamProvider<List<SecurityAlert>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  return (ref.watch(firebaseReadyProvider) && uid != null) ? ref.watch(socServiceProvider).watchUserAlerts(uid) : Stream.value(const []);
});

final userInvestigationsProvider = StreamProvider<List<InvestigationRecord>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  return (ref.watch(firebaseReadyProvider) && uid != null)
      ? ref.watch(socServiceProvider).watchUserInvestigations(uid)
      : Stream.value(const []);
});

final allInvestigationsProvider = StreamProvider<List<InvestigationRecord>>((ref) =>
    ref.watch(firebaseReadyProvider) ? ref.watch(socServiceProvider).watchAllInvestigations() : Stream.value(const []));

class SimulationState {
  final AttackScenario? scenario;
  final List<SecurityEvent> emittedEvents;
  final bool isRunning;
  final SecurityAlert? generatedAlert;
  const SimulationState({this.scenario, this.emittedEvents = const [], this.isRunning = false, this.generatedAlert});

  double get progress {
    final total = scenario?.syntheticEvents.length ?? 0;
    return total == 0 ? 0 : (emittedEvents.length / total).clamp(0.0, 1.0);
  }
}

final simulationProvider = NotifierProvider<SimulationNotifier, SimulationState>(SimulationNotifier.new);

class SimulationNotifier extends Notifier<SimulationState> {
  Timer? _timer;
  final _uuid = const Uuid();

  @override
  SimulationState build() {
    ref.onDispose(() => _timer?.cancel());
    return const SimulationState();
  }

  Future<void> startSimulation(AttackScenario scn) async {
    _timer?.cancel();
    final simId = 'sim_${_uuid.v4().substring(0, 8)}';
    final uid = ref.read(authServiceProvider).currentUser?.uid ?? 'local';
    state = SimulationState(scenario: scn, isRunning: true);
    if (ref.read(firebaseReadyProvider)) {
      try {
        await ref.read(socServiceProvider).saveSimulationStart(simId, uid, scn);
      } catch (_) {}
    }

    int i = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 550), (t) async {
      if (i >= scn.syntheticEvents.length) {
        t.cancel();
        final suspicious = state.emittedEvents.where((e) => e.isSuspicious).toList();
        SecurityAlert? alert;
        if (suspicious.isNotEmpty) {
          final f = suspicious.first;
          alert = SecurityAlert(
            alertId: 'alt_${_uuid.v4().substring(0, 8)}',
            scenarioId: scn.id,
            simulationId: simId,
            userId: uid,
            title: '${scn.category}: ${scn.title}',
            description: 'Rule ${scn.ruleId} matched (${scn.ruleConditionSummary}). ${suspicious.length} suspicious events flagged.',
            ruleId: scn.ruleId,
            eventSource: f.eventType,
            sourceIp: f.sourceIp,
            destinationIp: f.destinationIp,
            username: f.username,
            timestamp: DateTime.now(),
            severity: scn.defaultSeverity,
            mitreTechnique: scn.mitreTechnique,
            relatedLogs: state.emittedEvents.map((e) => e.toLogLine()).toList(),
            mlFeatures: scn.mlFeatures,
          );
          if (ref.read(firebaseReadyProvider)) {
            try {
              await ref.read(socServiceProvider).createAlert(alert);
            } catch (_) {}
          }
          try {
            await ref.read(notificationServiceProvider).show(
                  id: alert.alertId.hashCode,
                  title: '${alert.severity} Alert • ${alert.ruleId}',
                  body: alert.title,
                );
          } catch (_) {}
        }
        state = SimulationState(scenario: scn, emittedEvents: state.emittedEvents, generatedAlert: alert);
        return;
      }
      state = SimulationState(scenario: scn, emittedEvents: [...state.emittedEvents, scn.syntheticEvents[i++]], isRunning: true);
    });
  }
}

// --- AI, TFLite & NIST NVD ---
class NvdSearchState {
  final bool isLoading;
  final List<CveItem> results;
  final String? error;
  final String lastQuery;
  const NvdSearchState({this.isLoading = false, this.results = const [], this.error, this.lastQuery = ''});
}

final nvdSearchProvider = NotifierProvider<NvdSearchNotifier, NvdSearchState>(NvdSearchNotifier.new);

class NvdSearchNotifier extends Notifier<NvdSearchState> {
  @override
  NvdSearchState build() => const NvdSearchState();

  Future<void> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    state = NvdSearchState(isLoading: true, lastQuery: q);
    try {
      state = NvdSearchState(results: await ref.read(nvdApiServiceProvider).searchVulnerabilities(q), lastQuery: q);
    } catch (e) {
      state = NvdSearchState(error: AppFailure.fromException(e).message, lastQuery: q);
    }
  }

  Future<void> retry() => search(state.lastQuery);
}

class AiAnalysisState {
  final bool isLoading;
  final GeminiAnalysisResult? geminiResult;
  final MlPrediction? mlResult;
  final String? mlError;
  final String? error;
  const AiAnalysisState({this.isLoading = false, this.geminiResult, this.mlResult, this.mlError, this.error});
}

final aiAnalysisProvider = NotifierProvider<AiAnalysisNotifier, AiAnalysisState>(AiAnalysisNotifier.new);

class AiAnalysisNotifier extends Notifier<AiAnalysisState> {
  @override
  AiAnalysisState build() => const AiAnalysisState();

  Future<void> runLocalMlOnly({required String rawLogs, List<double>? knownFeatures}) async {
    final tflite = ref.read(tfliteServiceProvider);
    try {
      final ml = await tflite.classifyFeatures(knownFeatures ?? tflite.extractFeaturesFromText(rawLogs));
      state = AiAnalysisState(mlResult: ml, geminiResult: state.geminiResult);
    } catch (e) {
      state = AiAnalysisState(mlError: 'On-device TFLite error: $e', geminiResult: state.geminiResult);
    }
  }

  Future<void> runHybridAnalysis({required String title, required String rawLogs, List<double>? knownFeatures}) async {
    state = const AiAnalysisState(isLoading: true);
    final tflite = ref.read(tfliteServiceProvider);
    MlPrediction? ml;
    String? mlErr;
    try {
      ml = await tflite.classifyFeatures(knownFeatures ?? tflite.extractFeaturesFromText(rawLogs));
    } catch (e) {
      mlErr = 'On-device TFLite error: $e';
    }
    try {
      final gem = await ref.read(geminiServiceProvider).analyzeSecurityLogs(title: title, rawLogs: rawLogs);
      state = AiAnalysisState(geminiResult: gem, mlResult: ml, mlError: mlErr);
    } catch (e) {
      state = AiAnalysisState(mlResult: ml, mlError: mlErr, error: AppFailure.fromException(e).message);
    }
  }

  void clear() => state = const AiAnalysisState();
}

// --- Comms & Gamification ---
final conversationsProvider = StreamProvider<List<ConversationModel>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  return (ref.watch(firebaseReadyProvider) && uid != null)
      ? ref.watch(chatServiceProvider).watchUserConversations(uid)
      : Stream.value(const []);
});

final allAnalystsProvider = StreamProvider<List<UserModel>>((ref) =>
    ref.watch(firebaseReadyProvider) ? ref.watch(userServiceProvider).watchAllUsers() : Stream.value(const []));

final leaderboardProvider = StreamProvider<List<UserModel>>((ref) =>
    ref.watch(firebaseReadyProvider) ? ref.watch(userServiceProvider).watchLeaderboard() : Stream.value(const []));

final incomingCallProvider = StreamProvider<CallModel?>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  return (ref.watch(firebaseReadyProvider) && uid != null)
      ? ref.watch(webrtcServiceProvider).watchIncomingCall(uid)
      : Stream.value(null);
});
