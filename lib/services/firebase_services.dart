import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/app_models.dart';
import '../widgets/app_core.dart';

class SecureKeyService {
  static const _geminiKey = 'cyberlab_gemini_api_key';
  static const _nvdKey = 'cyberlab_nvd_api_key';
  static const _defineGemini = String.fromEnvironment('GEMINI_API_KEY');
  final _storage = const FlutterSecureStorage();

  Future<String?> _read(String key, String envName, [String define = '']) async {
    final stored = (await _storage.read(key: key))?.trim();
    if (stored != null && stored.isNotEmpty) return stored;
    if (define.trim().isNotEmpty) return define.trim();
    if (dotenv.isInitialized) {
      final v = dotenv.env[envName]?.trim();
      if (v != null && v.isNotEmpty && v != 'your_gemini_api_key_here') return v;
    }
    return null;
  }

  Future<String?> getGeminiApiKey() => _read(_geminiKey, 'GEMINI_API_KEY', _defineGemini);
  Future<void> saveGeminiApiKey(String k) => _storage.write(key: _geminiKey, value: k.trim());
  Future<void> clearGeminiApiKey() => _storage.delete(key: _geminiKey);
  Future<String?> getNvdApiKey() => _read(_nvdKey, 'NVD_API_KEY');
  Future<void> saveNvdApiKey(String k) => _storage.write(key: _nvdKey, value: k.trim());
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<UserCredential> register(String email, String password, String fullName) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await cred.user?.updateDisplayName(fullName.trim());
      return cred;
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> sendEmailVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }
}

class UserService {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  Future<void> createUserProfile(UserModel u) async {
    try {
      await _users.doc(u.uid).set(u.toJson());
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Stream<UserModel?> watchUserProfile(String uid) =>
      _users.doc(uid).snapshots().map((d) => d.exists ? UserModel.fromFirestore(d) : null);

  Future<void> updateOnline(String uid, bool online) async {
    try {
      await _users.doc(uid).update({'isOnline': online});
    } catch (_) {}
  }

  Future<void> recordScenarioCompletion({
    required String uid,
    required String scenarioId,
    required int earnedXp,
    required double investigationScore,
    List<String> newBadges = const [],
  }) async {
    try {
      await _db.runTransaction((tx) async {
        final ref = _users.doc(uid);
        final snap = await tx.get(ref);
        if (!snap.exists) return;
        final u = UserModel.fromFirestore(snap);
        final xp = u.xp + earnedXp;
        final total = u.totalInvestigations + 1;
        final avg = ((u.averageScore * u.totalInvestigations) + investigationScore) / total;
        tx.update(ref, {
          'xp': xp,
          'level': (xp ~/ 250) + 1,
          'completedScenarios': {...u.completedScenarios, scenarioId}.toList(),
          'totalInvestigations': total,
          'averageScore': double.parse(avg.toStringAsFixed(1)),
          'badges': {...u.badges, ...newBadges}.toList(),
        });
      });
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Stream<List<UserModel>> watchLeaderboard([int limit = 25]) => _users
      .orderBy('xp', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(UserModel.fromFirestore).toList());

  Stream<List<UserModel>> watchAllUsers() =>
      _users.orderBy('fullName').snapshots().map((s) => s.docs.map(UserModel.fromFirestore).toList());
}

class UploadedMedia {
  final String? downloadUrl;
  final String? compressedBase64Fallback;
  const UploadedMedia({this.downloadUrl, this.compressedBase64Fallback});
}

class StorageService {
  final _storage = FirebaseStorage.instance;

  Future<UploadedMedia> uploadChatImage(File file, String convId, String fileName) async {
    try {
      final ref = _storage.ref('chat_media/$convId/$fileName');
      await ref.putFile(file).timeout(const Duration(seconds: 12));
      return UploadedMedia(downloadUrl: await ref.getDownloadURL());
    } catch (_) {
      final bytes = await file.readAsBytes();
      if (bytes.length > 450000) {
        throw const AppFailure('Image exceeds 450KB Spark fallback. Pick a smaller image or enable Storage.');
      }
      return UploadedMedia(compressedBase64Fallback: base64Encode(bytes));
    }
  }
}

class NotificationService {
  static const _channel = AndroidNotificationChannel(
    'cyberlab_alerts',
    'CYBERLAB Alerts & Comms',
    importance: Importance.high,
  );
  final _local = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    await _local.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ));
    final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel);
    await android?.requestNotificationsPermission();
    _ready = true;
  }

  Future<void> registerPushNotifications() async {
    try {
      final m = FirebaseMessaging.instance;
      await m.requestPermission();
      await m.register();
      FirebaseMessaging.onMessage.listen((msg) {
        final n = msg.notification;
        if (n != null) show(id: msg.hashCode, title: n.title ?? 'Smart CYBERLAB', body: n.body ?? '');
      });
    } catch (_) {}
  }

  Future<void> show({required int id, required String title, required String body}) async {
    if (!_ready) return;
    await _local.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails('cyberlab_alerts', 'CYBERLAB Alerts & Comms', importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}

class SocFirestoreService {
  final _db = FirebaseFirestore.instance;

  Stream<List<AttackScenario>> watchScenarios() => _db
      .collection('scenarios')
      .where('published', isEqualTo: true)
      .snapshots()
      .map((s) {
        final byId = {for (final x in ScenarioBank.defaultScenarios) x.id: x};
        for (final d in s.docs) {
          byId[d.id] = AttackScenario.fromJson({...d.data(), 'id': d.id});
        }
        return byId.values.toList();
      });

  Future<void> publishScenario(AttackScenario scn) =>
      _db.collection('scenarios').doc(scn.id).set(scn.toJson()).catchError((e) => throw AppFailure.fromException(e));

  Future<void> saveSimulationStart(String simId, String uid, AttackScenario scn) =>
      _db.collection('simulations').doc(simId).set({
        'simulationId': simId,
        'userId': uid,
        'scenarioId': scn.id,
        'scenarioTitle': scn.title,
        'status': 'running',
        'startedAt': Timestamp.now(),
        'eventCount': scn.syntheticEvents.length,
      }).catchError((e) => throw AppFailure.fromException(e));

  Future<void> createAlert(SecurityAlert a) =>
      _db.collection('alerts').doc(a.alertId).set(a.toJson()).catchError((e) => throw AppFailure.fromException(e));

  Future<void> updateAlertStatus(String id, String status) =>
      _db.collection('alerts').doc(id).update({'status': status}).catchError((e) => throw AppFailure.fromException(e));

  Stream<List<SecurityAlert>> watchUserAlerts(String uid) =>
      _db.collection('alerts').where('userId', isEqualTo: uid).snapshots().map((s) {
        final list = s.docs.map((d) => SecurityAlert.fromJson({...d.data(), 'alertId': d.id})).toList();
        list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return list;
      });

  Future<void> submitInvestigation(InvestigationRecord rec) async {
    try {
      await _db.collection('incidents').doc(rec.incidentId).set(rec.toJson());
      await _db.collection('investigationReports').doc('rep_${rec.incidentId}').set({
        'reportId': 'rep_${rec.incidentId}',
        'userId': rec.userId,
        'incidentId': rec.incidentId,
        'findings': rec.notes,
        'aiAnalysis': rec.aiSummary ?? '',
        'finalConclusion': rec.conclusion,
        'score': rec.score,
        'createdAt': Timestamp.fromDate(rec.createdAt),
      });
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Stream<List<InvestigationRecord>> watchUserInvestigations(String uid) =>
      _db.collection('incidents').where('userId', isEqualTo: uid).snapshots().map((s) {
        final list = s.docs.map((d) => InvestigationRecord.fromJson({...d.data(), 'incidentId': d.id})).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  Stream<List<InvestigationRecord>> watchAllInvestigations() => _db
      .collection('incidents')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map((d) => InvestigationRecord.fromJson({...d.data(), 'incidentId': d.id})).toList());
}

/// Deterministic, isolated synthetic attack scenario bank (all 5 required categories).
class ScenarioBank {
  ScenarioBank._();

  static List<AttackScenario> get defaultScenarios {
    final t = DateTime(2026, 12, 5, 2, 14, 0);
    return [
      AttackScenario(
        id: 'scn_brute_force',
        title: 'SSH & Portal Brute Force Surge',
        description: 'Detect rapid automated credential stuffing against an admin account from an external node.',
        category: 'Brute Force',
        difficulty: 'Easy',
        learningObjectives: const ['Spot repeated auth failures', 'Correlate source IP', 'Recommend IP containment'],
        durationMinutes: 5,
        xpReward: 150,
        ruleId: 'RULE-AUTH-001',
        ruleConditionSummary: '>= 10 failed logins from same IP within 60s',
        mitreTechnique: 'T1110 - Brute Force',
        defaultSeverity: 'Critical',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Block Source IP & Enforce MFA',
        mlFeatures: const [0.95, 0.35, 0.05, 0.05, 0.0],
        syntheticEvents: [
          SecurityEvent(id: 'bf_0', timestamp: t, eventType: 'AUTH_OK', sourceIp: '10.24.1.15', destinationIp: '10.0.0.10', username: 'svc_monitor', message: 'Health check login succeeded'),
          ...List.generate(
            12,
            (i) => SecurityEvent(
              id: 'bf_$i',
              timestamp: t.add(Duration(seconds: 4 + i * 3)),
              eventType: 'AUTH_FAIL',
              sourceIp: '185.220.101.42',
              destinationIp: '10.0.0.10',
              username: i.isEven ? 'admin' : 'root',
              message: 'SSH invalid password attempt #${i + 1} (port 22)',
              isSuspicious: true,
            ),
          ),
          SecurityEvent(id: 'bf_end', timestamp: t.add(const Duration(seconds: 45)), eventType: 'IDS_TRIGGER', sourceIp: '185.220.101.42', destinationIp: '10.0.0.10', username: 'admin', message: 'Threshold exceeded: 12 consecutive failures', isSuspicious: true),
        ],
      ),
      AttackScenario(
        id: 'scn_phishing',
        title: 'Spoofed Payroll MFA Phishing',
        description: 'Investigate a flagged corporate email urging staff to verify payroll credentials on a lookalike URL.',
        category: 'Phishing',
        difficulty: 'Easy',
        learningObjectives: const ['Analyze SPF/DKIM failures', 'Spot typosquatted URLs', 'Contain exposed credentials'],
        durationMinutes: 5,
        xpReward: 150,
        ruleId: 'RULE-MAIL-004',
        ruleConditionSummary: 'SPF=FAIL + urgent link to lookalike domain',
        mitreTechnique: 'T1566.002 - Spearphishing Link',
        defaultSeverity: 'High',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Quarantine Email & Reset Password',
        mlFeatures: const [0.10, 0.25, 0.05, 0.05, 0.96],
        syntheticEvents: [
          SecurityEvent(id: 'ph_1', timestamp: t.add(const Duration(minutes: 10)), eventType: 'MAIL_GATEWAY', sourceIp: '91.132.147.88', username: 'sara.hr@cyberlab.edu', message: 'URGENT: Payroll MFA Suspended from hr-support@payr0ll-portal.xyz', isSuspicious: true),
          SecurityEvent(id: 'ph_2', timestamp: t.add(const Duration(minutes: 10, seconds: 5)), eventType: 'SPF_CHECK', sourceIp: '91.132.147.88', username: 'sara.hr@cyberlab.edu', message: 'SPF=FAIL DKIM=NONE DMARC=QUARANTINE', isSuspicious: true),
          SecurityEvent(id: 'ph_3', timestamp: t.add(const Duration(minutes: 11)), eventType: 'PROXY_HTTP', sourceIp: '10.24.4.89', destinationIp: '104.21.99.12', username: 'sara.hr', message: 'GET https://payr0ll-portal.xyz/auth/verify?token=demo_indicator', isSuspicious: true),
        ],
      ),
      AttackScenario(
        id: 'scn_suspicious_login',
        title: 'Impossible Travel Login Anomaly',
        description: 'An account authenticated from two distant countries within 8 minutes via a Tor/hosting exit node.',
        category: 'Suspicious Login',
        difficulty: 'Medium',
        learningObjectives: const ['Compare geo & timestamps', 'Detect Tor/VPN anomalies', 'Revoke suspicious sessions'],
        durationMinutes: 6,
        xpReward: 180,
        ruleId: 'RULE-GEO-007',
        ruleConditionSummary: 'Logins > 2000 km apart within 15 minutes',
        mitreTechnique: 'T1078 - Valid Accounts',
        defaultSeverity: 'High',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Disable Account & Revoke Sessions',
        mlFeatures: const [0.30, 0.95, 0.15, 0.10, 0.05],
        syntheticEvents: [
          SecurityEvent(id: 'sl_1', timestamp: t, eventType: 'SSO_LOGIN', sourceIp: '156.200.45.12', username: 'eng_karim', message: 'Login OK geo=Alexandria,EG device=MacBook-Pro'),
          SecurityEvent(id: 'sl_2', timestamp: t.add(const Duration(minutes: 8)), eventType: 'SSO_LOGIN', sourceIp: '194.36.88.210', username: 'eng_karim', message: 'Login OK geo=Frankfurt,DE ASN=AS208091 (Tor Exit)', isSuspicious: true),
          SecurityEvent(id: 'sl_3', timestamp: t.add(const Duration(minutes: 9)), eventType: 'API_ACCESS', sourceIp: '194.36.88.210', username: 'eng_karim', message: 'Enumerated /api/v1/secrets/keys after login', isSuspicious: true),
        ],
      ),
      AttackScenario(
        id: 'scn_priv_esc',
        title: 'Unauthorized Admin Privilege Escalation',
        description: 'An intern account ran an encoded script and gained Domain Administrators membership.',
        category: 'Privilege Escalation',
        difficulty: 'Hard',
        learningObjectives: const ['Track group changes', 'Spot encoded PowerShell', 'Escalate compromised accounts'],
        durationMinutes: 7,
        xpReward: 220,
        ruleId: 'RULE-IAM-012',
        ruleConditionSummary: 'Non-admin added to Admin group after script run',
        mitreTechnique: 'T1068 / T1098 - Account Manipulation',
        defaultSeverity: 'Critical',
        expectedConclusion: 'Requires Escalation',
        expectedResponse: 'Disable Account & Escalate to Tier-2',
        mlFeatures: const [0.20, 0.25, 0.98, 0.20, 0.0],
        syntheticEvents: [
          SecurityEvent(id: 'pe_1', timestamp: t, eventType: 'EDR_PROCESS', sourceIp: '10.24.8.44', username: 'intern_ali', message: 'powershell.exe -EncodedCommand SQBFAFg... (simulated)', isSuspicious: true),
          SecurityEvent(id: 'pe_2', timestamp: t.add(const Duration(seconds: 18)), eventType: 'IAM_AUDIT', sourceIp: '10.24.8.44', username: 'intern_ali', message: 'EventID 4728: intern_ali added to Domain Admins', isSuspicious: true),
          SecurityEvent(id: 'pe_3', timestamp: t.add(const Duration(seconds: 35)), eventType: 'AUTH_POLICY', sourceIp: '10.24.8.44', destinationIp: '10.0.0.5', username: 'intern_ali', message: 'Attempted NTDS backup utility launch on DC-01', isSuspicious: true),
        ],
      ),
      AttackScenario(
        id: 'scn_exfil',
        title: 'Late-Night Sensitive Data Exfiltration',
        description: 'Large encrypted archive transfer detected outbound from finance server at 03:14 AM.',
        category: 'Data Exfiltration',
        difficulty: 'Hard',
        learningObjectives: const ['Spot outbound byte spikes', 'Correlate DB dumps', 'Block egress traffic'],
        durationMinutes: 7,
        xpReward: 220,
        ruleId: 'RULE-NET-019',
        ruleConditionSummary: 'Outbound > 300MB to uncategorized IP off-hours',
        mitreTechnique: 'T1041 - Exfiltration Over C2 Channel',
        defaultSeverity: 'Critical',
        expectedConclusion: 'True Positive',
        expectedResponse: 'Block Destination IP & Isolate Host',
        mlFeatures: const [0.15, 0.40, 0.35, 0.97, 0.0],
        syntheticEvents: [
          SecurityEvent(id: 'ex_1', timestamp: t.add(const Duration(hours: 1)), eventType: 'DB_QUERY', sourceIp: '10.0.2.21', username: 'fin_backup', message: 'SELECT * FROM customer_records INTO OUTFILE dump.tar.gz', isSuspicious: true),
          SecurityEvent(id: 'ex_2', timestamp: t.add(const Duration(hours: 1, minutes: 2)), eventType: 'FIREWALL_EGRESS', sourceIp: '10.0.2.21', destinationIp: '45.142.120.99', username: 'fin_backup', message: 'TCP/443 outbound bytes=428MB duration=95s', isSuspicious: true),
          SecurityEvent(id: 'ex_3', timestamp: t.add(const Duration(hours: 1, minutes: 4)), eventType: 'DLP_ALERT', sourceIp: '10.0.2.21', destinationIp: '45.142.120.99', message: 'DLP flagged compressed archive leaving perimeter', isSuspicious: true),
        ],
      ),
    ];
  }
}
