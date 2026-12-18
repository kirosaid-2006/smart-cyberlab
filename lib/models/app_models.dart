import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _parseDate(dynamic raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
  return DateTime.now();
}

List<String> _strList(dynamic raw, [List<String> fallback = const []]) =>
    raw is List ? List<String>.from(raw) : fallback;

List<double> _dblList(dynamic raw, List<double> fallback) =>
    raw is List ? raw.map((e) => (e as num).toDouble()).toList() : fallback;

enum UserRole {
  trainee,
  instructor;

  String get displayName => this == instructor ? 'Instructor' : 'SOC Trainee';
  static UserRole fromString(String? v) =>
      v?.toLowerCase() == 'instructor' ? instructor : trainee;
}

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String? photoUrl;
  final UserRole role;
  final DateTime createdAt;
  final int xp;
  final int level;
  final List<String> completedScenarios;
  final double averageScore;
  final int totalInvestigations;
  final List<String> badges;
  final String? fcmToken;
  final bool isOnline;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.photoUrl,
    this.role = UserRole.trainee,
    required this.createdAt,
    this.xp = 0,
    this.level = 1,
    this.completedScenarios = const [],
    this.averageScore = 0.0,
    this.totalInvestigations = 0,
    this.badges = const ['SOC Beginner'],
    this.fcmToken,
    this.isOnline = true,
  });

  bool get isInstructor => role == UserRole.instructor;
  int get xpForNextLevel => level * 250;
  double get levelProgress => ((xp - (level - 1) * 250) / 250).clamp(0.0, 1.0);

  String get rankTitle {
    if (level >= 8) return 'Lead Threat Hunter';
    if (level >= 5) return 'Tier-2 SOC Analyst';
    if (level >= 3) return 'Incident Responder';
    if (level >= 2) return 'Alert Hunter';
    return 'SOC Beginner';
  }

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        uid: (j['uid'] ?? '') as String,
        fullName: (j['fullName'] ?? 'Analyst') as String,
        email: (j['email'] ?? '') as String,
        photoUrl: j['photoUrl'] as String?,
        role: UserRole.fromString(j['role'] as String?),
        createdAt: _parseDate(j['createdAt']),
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        level: (j['level'] as num?)?.toInt() ?? 1,
        completedScenarios: _strList(j['completedScenarios']),
        averageScore: (j['averageScore'] as num?)?.toDouble() ?? 0.0,
        totalInvestigations: (j['totalInvestigations'] as num?)?.toInt() ?? 0,
        badges: _strList(j['badges'], const ['SOC Beginner']),
        fcmToken: j['fcmToken'] as String?,
        isOnline: (j['isOnline'] as bool?) ?? true,
      );

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) =>
      UserModel.fromJson({...?doc.data(), 'uid': doc.id});

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'photoUrl': photoUrl,
        'role': role.name,
        'createdAt': Timestamp.fromDate(createdAt),
        'xp': xp,
        'level': level,
        'completedScenarios': completedScenarios,
        'averageScore': averageScore,
        'totalInvestigations': totalInvestigations,
        'badges': badges,
        'fcmToken': fcmToken,
        'isOnline': isOnline,
      };
}

class SecurityEvent {
  final String id;
  final DateTime timestamp;
  final String eventType;
  final String sourceIp;
  final String? destinationIp;
  final String? username;
  final String message;
  final bool isSuspicious;

  const SecurityEvent({
    required this.id,
    required this.timestamp,
    required this.eventType,
    required this.sourceIp,
    this.destinationIp,
    this.username,
    required this.message,
    this.isSuspicious = false,
  });

  factory SecurityEvent.fromJson(Map<String, dynamic> j) => SecurityEvent(
        id: (j['id'] ?? '') as String,
        timestamp: _parseDate(j['timestamp']),
        eventType: (j['eventType'] ?? 'LOG') as String,
        sourceIp: (j['sourceIp'] ?? '0.0.0.0') as String,
        destinationIp: j['destinationIp'] as String?,
        username: j['username'] as String?,
        message: (j['message'] ?? '') as String,
        isSuspicious: (j['isSuspicious'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'eventType': eventType,
        'sourceIp': sourceIp,
        'destinationIp': destinationIp,
        'username': username,
        'message': message,
        'isSuspicious': isSuspicious,
      };

  String toLogLine() {
    final t = timestamp.toIso8601String().substring(11, 19);
    final dst = destinationIp != null ? ' dst=$destinationIp' : '';
    final usr = username != null ? ' user=$username' : '';
    return '[$t] $eventType src=$sourceIp$dst$usr | $message';
  }
}

class AttackScenario {
  final String id;
  final String title;
  final String description;
  final String category;
  final String difficulty;
  final List<String> learningObjectives;
  final int durationMinutes;
  final int xpReward;
  final String ruleId;
  final String ruleConditionSummary;
  final String mitreTechnique;
  final String defaultSeverity;
  final String expectedConclusion;
  final String expectedResponse;
  final List<SecurityEvent> syntheticEvents;
  final List<double> mlFeatures;
  final String createdBy;
  final bool published;

  const AttackScenario({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.learningObjectives,
    required this.durationMinutes,
    required this.xpReward,
    required this.ruleId,
    required this.ruleConditionSummary,
    required this.mitreTechnique,
    required this.defaultSeverity,
    required this.expectedConclusion,
    required this.expectedResponse,
    required this.syntheticEvents,
    required this.mlFeatures,
    this.createdBy = 'system',
    this.published = true,
  });

  factory AttackScenario.fromJson(Map<String, dynamic> j) => AttackScenario(
        id: (j['id'] ?? j['scenarioId'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        category: (j['category'] ?? 'Brute Force') as String,
        difficulty: (j['difficulty'] ?? 'Easy') as String,
        learningObjectives: _strList(j['learningObjectives']),
        durationMinutes: (j['durationMinutes'] as num?)?.toInt() ?? 5,
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 100,
        ruleId: (j['ruleId'] ?? 'RULE-GEN-01') as String,
        ruleConditionSummary:
            (j['ruleConditionSummary'] ?? 'Threshold exceeded') as String,
        mitreTechnique: (j['mitreTechnique'] ?? 'T1110') as String,
        defaultSeverity: (j['defaultSeverity'] ?? 'High') as String,
        expectedConclusion:
            (j['expectedConclusion'] ?? 'True Positive') as String,
        expectedResponse:
            (j['expectedResponse'] ?? 'Block Source IP') as String,
        syntheticEvents: (j['syntheticEvents'] as List<dynamic>? ?? [])
            .map((e) => SecurityEvent.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        mlFeatures: _dblList(j['mlFeatures'], const [0.5, 0.2, 0.0, 0.1, 0.0]),
        createdBy: (j['createdBy'] ?? 'system') as String,
        published: (j['published'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'scenarioId': id,
        'title': title,
        'description': description,
        'category': category,
        'difficulty': difficulty,
        'learningObjectives': learningObjectives,
        'durationMinutes': durationMinutes,
        'xpReward': xpReward,
        'ruleId': ruleId,
        'ruleConditionSummary': ruleConditionSummary,
        'mitreTechnique': mitreTechnique,
        'defaultSeverity': defaultSeverity,
        'expectedConclusion': expectedConclusion,
        'expectedResponse': expectedResponse,
        'syntheticEvents': syntheticEvents.map((e) => e.toJson()).toList(),
        'mlFeatures': mlFeatures,
        'createdBy': createdBy,
        'published': published,
      };
}

class SecurityAlert {
  final String alertId;
  final String scenarioId;
  final String simulationId;
  final String userId;
  final String title;
  final String description;
  final String ruleId;
  final String eventSource;
  final String sourceIp;
  final String? destinationIp;
  final String? username;
  final DateTime timestamp;
  final String severity;
  final String mitreTechnique;
  final List<String> relatedLogs;
  final String status;
  final List<double> mlFeatures;

  const SecurityAlert({
    required this.alertId,
    required this.scenarioId,
    required this.simulationId,
    required this.userId,
    required this.title,
    required this.description,
    required this.ruleId,
    required this.eventSource,
    required this.sourceIp,
    this.destinationIp,
    this.username,
    required this.timestamp,
    required this.severity,
    required this.mitreTechnique,
    required this.relatedLogs,
    this.status = 'New',
    this.mlFeatures = const [0, 0, 0, 0, 0],
  });

  factory SecurityAlert.fromJson(Map<String, dynamic> j) => SecurityAlert(
        alertId: (j['alertId'] ?? '') as String,
        scenarioId: (j['scenarioId'] ?? '') as String,
        simulationId: (j['simulationId'] ?? '') as String,
        userId: (j['userId'] ?? '') as String,
        title: (j['title'] ?? 'Security Alert') as String,
        description: (j['description'] ?? '') as String,
        ruleId: (j['ruleId'] ?? 'RULE-001') as String,
        eventSource: (j['eventSource'] ?? 'SIEM Engine') as String,
        sourceIp: (j['sourceIp'] ?? '0.0.0.0') as String,
        destinationIp: j['destinationIp'] as String?,
        username: j['username'] as String?,
        timestamp: _parseDate(j['timestamp']),
        severity: (j['severity'] ?? 'Medium') as String,
        mitreTechnique: (j['mitreTechnique'] ?? 'T1110') as String,
        relatedLogs: _strList(j['relatedLogs']),
        status: (j['status'] ?? 'New') as String,
        mlFeatures: _dblList(j['mlFeatures'], const [0, 0, 0, 0, 0]),
      );

  Map<String, dynamic> toJson() => {
        'alertId': alertId,
        'scenarioId': scenarioId,
        'simulationId': simulationId,
        'userId': userId,
        'title': title,
        'description': description,
        'ruleId': ruleId,
        'eventSource': eventSource,
        'sourceIp': sourceIp,
        'destinationIp': destinationIp,
        'username': username,
        'timestamp': Timestamp.fromDate(timestamp),
        'severity': severity,
        'mitreTechnique': mitreTechnique,
        'relatedLogs': relatedLogs,
        'status': status,
        'mlFeatures': mlFeatures,
      };
}

class InvestigationRecord {
  final String incidentId;
  final String alertId;
  final String scenarioId;
  final String userId;
  final String userName;
  final String scenarioTitle;
  final String category;
  final String selectedSeverity;
  final String conclusion;
  final String responseAction;
  final String notes;
  final String? aiSummary;
  final double score;
  final int earnedXp;
  final String feedback;
  final DateTime createdAt;

  const InvestigationRecord({
    required this.incidentId,
    required this.alertId,
    required this.scenarioId,
    required this.userId,
    required this.userName,
    required this.scenarioTitle,
    required this.category,
    required this.selectedSeverity,
    required this.conclusion,
    required this.responseAction,
    required this.notes,
    this.aiSummary,
    required this.score,
    required this.earnedXp,
    required this.feedback,
    required this.createdAt,
  });

  factory InvestigationRecord.fromJson(Map<String, dynamic> j) =>
      InvestigationRecord(
        incidentId: (j['incidentId'] ?? '') as String,
        alertId: (j['alertId'] ?? '') as String,
        scenarioId: (j['scenarioId'] ?? '') as String,
        userId: (j['userId'] ?? '') as String,
        userName: (j['userName'] ?? 'Trainee') as String,
        scenarioTitle: (j['scenarioTitle'] ?? '') as String,
        category: (j['category'] ?? '') as String,
        selectedSeverity: (j['selectedSeverity'] ?? 'Medium') as String,
        conclusion: (j['conclusion'] ?? 'True Positive') as String,
        responseAction: (j['responseAction'] ?? '') as String,
        notes: (j['notes'] ?? '') as String,
        aiSummary: j['aiSummary'] as String?,
        score: (j['score'] as num?)?.toDouble() ?? 0.0,
        earnedXp: (j['earnedXp'] as num?)?.toInt() ?? 0,
        feedback: (j['feedback'] ?? '') as String,
        createdAt: _parseDate(j['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'incidentId': incidentId,
        'alertId': alertId,
        'scenarioId': scenarioId,
        'userId': userId,
        'userName': userName,
        'scenarioTitle': scenarioTitle,
        'category': category,
        'selectedSeverity': selectedSeverity,
        'conclusion': conclusion,
        'responseAction': responseAction,
        'notes': notes,
        'aiSummary': aiSummary,
        'score': score,
        'earnedXp': earnedXp,
        'feedback': feedback,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

class GeminiAnalysisResult {
  final String incidentSummary;
  final String threatCategory;
  final List<String> suspiciousIndicators;
  final String riskLevel;
  final int riskScore;
  final List<String> mitreTechniques;
  final List<String> investigationQuestions;
  final List<String> recommendedSteps;

  const GeminiAnalysisResult({
    required this.incidentSummary,
    required this.threatCategory,
    required this.suspiciousIndicators,
    required this.riskLevel,
    required this.riskScore,
    required this.mitreTechniques,
    required this.investigationQuestions,
    required this.recommendedSteps,
  });

  factory GeminiAnalysisResult.fromJson(Map<String, dynamic> j) =>
      GeminiAnalysisResult(
        incidentSummary:
            (j['incidentSummary'] ?? 'No summary returned.') as String,
        threatCategory: (j['threatCategory'] ?? 'Unknown') as String,
        suspiciousIndicators: _strList(j['suspiciousIndicators']),
        riskLevel: (j['riskLevel'] ?? 'Medium') as String,
        riskScore: ((j['riskScore'] as num?)?.toInt() ?? 50).clamp(0, 100),
        mitreTechniques: _strList(j['mitreTechniques']),
        investigationQuestions: _strList(j['investigationQuestions']),
        recommendedSteps: _strList(j['recommendedSteps']),
      );
}

class CveItem {
  final String cveId;
  final String description;
  final String publishedDate;
  final double? cvssScore;
  final String cvssSeverity;
  final String sourceIdentifier;
  final List<String> references;

  const CveItem({
    required this.cveId,
    required this.description,
    required this.publishedDate,
    this.cvssScore,
    required this.cvssSeverity,
    required this.sourceIdentifier,
    required this.references,
  });

  factory CveItem.fromJson(Map<String, dynamic> json) {
    final cve = json['cve'] is Map<String, dynamic>
        ? json['cve'] as Map<String, dynamic>
        : json;

    String desc = 'No English description available.';
    for (final item in (cve['descriptions'] as List<dynamic>? ?? [])) {
      if (item is Map && item['lang'] == 'en') {
        desc = (item['value'] ?? desc).toString();
        break;
      }
    }

    double? score;
    String severity = 'UNKNOWN';
    final metrics = cve['metrics'] as Map<String, dynamic>?;
    if (metrics != null) {
      final list = (metrics['cvssMetricV31'] ??
          metrics['cvssMetricV30'] ??
          metrics['cvssMetricV2']) as List<dynamic>?;
      if (list != null && list.isNotEmpty && list.first is Map) {
        final data = (list.first as Map)['cvssData'] as Map<String, dynamic>?;
        score = (data?['baseScore'] as num?)?.toDouble();
        severity = (data?['baseSeverity'] ??
                (list.first as Map)['baseSeverity'] ??
                'UNKNOWN')
            .toString()
            .toUpperCase();
      }
    }

    final pub = (cve['published'] ?? '').toString();
    return CveItem(
      cveId: (cve['id'] ?? 'CVE-UNKNOWN').toString(),
      description: desc,
      publishedDate: pub.length >= 10 ? pub.substring(0, 10) : pub,
      cvssScore: score,
      cvssSeverity: severity,
      sourceIdentifier: (cve['sourceIdentifier'] ?? 'NVD').toString(),
      references: (cve['references'] as List<dynamic>? ?? [])
          .map((r) => (r is Map ? r['url'] : null)?.toString() ?? '')
          .where((u) => u.isNotEmpty)
          .take(3)
          .toList(),
    );
  }
}

class ConversationModel {
  final String id;
  final String title;
  final String type;
  final List<String> participants;
  final String lastMessage;
  final DateTime lastMessageAt;

  const ConversationModel({
    required this.id,
    required this.title,
    required this.type,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> j) =>
      ConversationModel(
        id: (j['conversationId'] ?? j['id'] ?? '') as String,
        title: (j['title'] ?? 'SOC Room') as String,
        type: (j['type'] ?? 'direct') as String,
        participants: _strList(j['participants']),
        lastMessage: (j['lastMessage'] ?? '') as String,
        lastMessageAt: _parseDate(j['lastMessageAt']),
      );

  Map<String, dynamic> toJson() => {
        'conversationId': id,
        'title': title,
        'type': type,
        'participants': participants,
        'lastMessage': lastMessage,
        'lastMessageAt': Timestamp.fromDate(lastMessageAt),
      };
}

class ChatMessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String content;
  final String type;
  final String? attachmentUrl;
  final String? inlineImageBase64;
  final DateTime createdAt;
  final List<String> readBy;

  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.type = 'text',
    this.attachmentUrl,
    this.inlineImageBase64,
    required this.createdAt,
    this.readBy = const [],
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> j) => ChatMessageModel(
        id: (j['messageId'] ?? j['id'] ?? '') as String,
        conversationId: (j['conversationId'] ?? '') as String,
        senderId: (j['senderId'] ?? '') as String,
        senderName: (j['senderName'] ?? 'Analyst') as String,
        content: (j['content'] ?? '') as String,
        type: (j['type'] ?? 'text') as String,
        attachmentUrl: j['attachmentUrl'] as String?,
        inlineImageBase64: j['inlineImageBase64'] as String?,
        createdAt: _parseDate(j['createdAt']),
        readBy: _strList(j['readBy']),
      );

  Map<String, dynamic> toJson() => {
        'messageId': id,
        'conversationId': conversationId,
        'senderId': senderId,
        'senderName': senderName,
        'content': content,
        'type': type,
        'attachmentUrl': attachmentUrl,
        'inlineImageBase64': inlineImageBase64,
        'createdAt': Timestamp.fromDate(createdAt),
        'readBy': readBy,
      };
}

class CallModel {
  final String callId;
  final String callerId;
  final String callerName;
  final String receiverId;
  final String receiverName;
  final String status;
  final bool isVideo;
  final DateTime startedAt;

  const CallModel({
    required this.callId,
    required this.callerId,
    required this.callerName,
    required this.receiverId,
    required this.receiverName,
    required this.status,
    this.isVideo = true,
    required this.startedAt,
  });

  factory CallModel.fromJson(Map<String, dynamic> j) => CallModel(
        callId: (j['callId'] ?? '') as String,
        callerId: (j['callerId'] ?? '') as String,
        callerName: (j['callerName'] ?? 'Analyst') as String,
        receiverId: (j['receiverId'] ?? '') as String,
        receiverName: (j['receiverName'] ?? 'Analyst') as String,
        status: (j['status'] ?? 'ringing') as String,
        isVideo: (j['isVideo'] as bool?) ?? true,
        startedAt: _parseDate(j['startedAt']),
      );
}
