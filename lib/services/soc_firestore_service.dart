import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/errors/app_failure.dart';
import '../models/alert_model.dart';
import '../models/scenario_model.dart';
import '../models/simulation_model.dart';
import 'scenario_bank.dart';

class SocFirestoreService {
  final FirebaseFirestore _firestore;

  SocFirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _scenarios =>
      _firestore.collection('scenarios');

  CollectionReference<Map<String, dynamic>> get _alerts =>
      _firestore.collection('alerts');

  CollectionReference<Map<String, dynamic>> get _simulations =>
      _firestore.collection('simulations');

  CollectionReference<Map<String, dynamic>> get _incidents =>
      _firestore.collection('incidents');

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection('investigationReports');

  /// Streams published scenarios merged with built-in synthetic scenarios.
  Stream<List<AttackScenario>> watchScenarios() {
    return _scenarios.where('published', isEqualTo: true).snapshots().map((snap) {
      final remote = snap.docs
          .map((d) => AttackScenario.fromJson({...d.data(), 'id': d.id}))
          .toList();
      final byId = {for (final s in ScenarioBank.defaultScenarios) s.id: s};
      for (final s in remote) {
        byId[s.id] = s;
      }
      return byId.values.toList();
    });
  }

  Future<void> publishScenario(AttackScenario scenario) async {
    try {
      await _scenarios.doc(scenario.id).set(scenario.toJson());
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> saveSimulationStart({
    required String simulationId,
    required String userId,
    required AttackScenario scenario,
  }) async {
    try {
      await _simulations.doc(simulationId).set({
        'simulationId': simulationId,
        'userId': userId,
        'scenarioId': scenario.id,
        'scenarioTitle': scenario.title,
        'status': 'running',
        'startedAt': Timestamp.now(),
        'eventCount': scenario.syntheticEvents.length,
      });
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> createAlert(SecurityAlert alert) async {
    try {
      await _alerts.doc(alert.alertId).set(alert.toJson());
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> updateAlertStatus(String alertId, String status) async {
    try {
      await _alerts.doc(alertId).update({'status': status});
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Stream<List<SecurityAlert>> watchUserAlerts(String userId) {
    return _alerts
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => SecurityAlert.fromJson({...d.data(), 'alertId': d.id}))
              .toList();
          list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return list;
        });
  }

  Future<void> submitInvestigation(InvestigationRecord record) async {
    try {
      await _incidents.doc(record.incidentId).set(record.toJson());
      await _reports.doc('rep_${record.incidentId}').set({
        'reportId': 'rep_${record.incidentId}',
        'userId': record.userId,
        'incidentId': record.incidentId,
        'findings': record.notes,
        'aiAnalysis': record.aiSummary ?? '',
        'finalConclusion': record.conclusion,
        'score': record.score,
        'createdAt': Timestamp.fromDate(record.createdAt),
      });
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Stream<List<InvestigationRecord>> watchUserInvestigations(String userId) {
    return _incidents
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => InvestigationRecord.fromJson({...d.data(), 'incidentId': d.id}))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<InvestigationRecord>> watchAllInvestigations() {
    return _incidents
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => InvestigationRecord.fromJson({...d.data(), 'incidentId': d.id}))
            .toList());
  }
}
