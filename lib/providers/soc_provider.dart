import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/alert_model.dart';
import '../models/scenario_model.dart';
import '../models/security_event_model.dart';
import '../models/simulation_model.dart';
import '../services/scenario_bank.dart';
import '../services/soc_firestore_service.dart';
import 'auth_provider.dart';

final socServiceProvider = Provider<SocFirestoreService>((ref) {
  return SocFirestoreService();
});

final scenariosProvider = StreamProvider<List<AttackScenario>>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  if (!ready) return Stream.value(ScenarioBank.defaultScenarios);
  return ref.watch(socServiceProvider).watchScenarios();
});

final userAlertsProvider = StreamProvider<List<SecurityAlert>>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  final user = ref.watch(authStateProvider).value;
  if (!ready || user == null) return Stream.value(const []);
  return ref.watch(socServiceProvider).watchUserAlerts(user.uid);
});

final userInvestigationsProvider =
    StreamProvider<List<InvestigationRecord>>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  final user = ref.watch(authStateProvider).value;
  if (!ready || user == null) return Stream.value(const []);
  return ref.watch(socServiceProvider).watchUserInvestigations(user.uid);
});

class SimulationState {
  final AttackScenario? scenario;
  final String? simulationId;
  final List<SecurityEvent> emittedEvents;
  final bool isRunning;
  final bool detectionTriggered;
  final SecurityAlert? generatedAlert;

  const SimulationState({
    this.scenario,
    this.simulationId,
    this.emittedEvents = const [],
    this.isRunning = false,
    this.detectionTriggered = false,
    this.generatedAlert,
  });

  double get progress {
    final total = scenario?.syntheticEvents.length ?? 0;
    if (total == 0) return 0;
    return (emittedEvents.length / total).clamp(0.0, 1.0);
  }
}

final simulationProvider =
    NotifierProvider<SimulationNotifier, SimulationState>(
  SimulationNotifier.new,
);

class SimulationNotifier extends Notifier<SimulationState> {
  Timer? _timer;
  final _uuid = const Uuid();

  @override
  SimulationState build() {
    ref.onDispose(() => _timer?.cancel());
    return const SimulationState();
  }

  Future<void> startSimulation(AttackScenario scenario) async {
    _timer?.cancel();
    final simId = 'sim_${_uuid.v4().substring(0, 8)}';
    final uid = ref.read(authServiceProvider).currentUser?.uid ?? 'local';

    state = SimulationState(
      scenario: scenario,
      simulationId: simId,
      emittedEvents: const [],
      isRunning: true,
    );

    if (ref.read(firebaseReadyProvider)) {
      try {
        await ref.read(socServiceProvider).saveSimulationStart(
              simulationId: simId,
              userId: uid,
              scenario: scenario,
            );
      } catch (_) {}
    }

    int index = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 550), (timer) async {
      if (index >= scenario.syntheticEvents.length) {
        timer.cancel();
        await _evaluateDetectionRules(scenario, simId, uid);
        return;
      }

      final nextEvent = scenario.syntheticEvents[index];
      index++;
      state = SimulationState(
        scenario: scenario,
        simulationId: simId,
        emittedEvents: [...state.emittedEvents, nextEvent],
        isRunning: true,
      );
    });
  }

  Future<void> _evaluateDetectionRules(
    AttackScenario scenario,
    String simId,
    String uid,
  ) async {
    final suspicious = state.emittedEvents.where((e) => e.isSuspicious).toList();
    if (suspicious.isEmpty) {
      state = SimulationState(
        scenario: scenario,
        simulationId: simId,
        emittedEvents: state.emittedEvents,
        isRunning: false,
      );
      return;
    }

    final firstSuspicious = suspicious.first;
    final alert = SecurityAlert(
      alertId: 'alt_${_uuid.v4().substring(0, 8)}',
      scenarioId: scenario.id,
      simulationId: simId,
      userId: uid,
      title: '${scenario.category}: ${scenario.title}',
      description:
          'Rule ${scenario.ruleId} matched (${scenario.ruleConditionSummary}). ${suspicious.length} suspicious events flagged.',
      ruleId: scenario.ruleId,
      eventSource: firstSuspicious.eventType,
      sourceIp: firstSuspicious.sourceIp,
      destinationIp: firstSuspicious.destinationIp,
      username: firstSuspicious.username,
      timestamp: DateTime.now(),
      severity: scenario.defaultSeverity,
      mitreTechnique: scenario.mitreTechnique,
      relatedLogs: state.emittedEvents.map((e) => e.toLogLine()).toList(),
      status: 'New',
      mlFeatures: scenario.mlFeatures,
    );

    if (ref.read(firebaseReadyProvider)) {
      try {
        await ref.read(socServiceProvider).createAlert(alert);
      } catch (_) {}
    }

    state = SimulationState(
      scenario: scenario,
      simulationId: simId,
      emittedEvents: state.emittedEvents,
      isRunning: false,
      detectionTriggered: true,
      generatedAlert: alert,
    );
  }

  void reset() {
    _timer?.cancel();
    state = const SimulationState();
  }
}
