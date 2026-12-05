import 'package:cloud_firestore/cloud_firestore.dart';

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
    this.mlFeatures = const [0.0, 0.0, 0.0, 0.0, 0.0],
  });

  factory SecurityAlert.fromJson(Map<String, dynamic> json) {
    final rawTs = json['timestamp'];
    DateTime ts;
    if (rawTs is Timestamp) {
      ts = rawTs.toDate();
    } else if (rawTs is String) {
      ts = DateTime.tryParse(rawTs) ?? DateTime.now();
    } else {
      ts = DateTime.now();
    }

    return SecurityAlert(
      alertId: (json['alertId'] ?? '') as String,
      scenarioId: (json['scenarioId'] ?? '') as String,
      simulationId: (json['simulationId'] ?? '') as String,
      userId: (json['userId'] ?? '') as String,
      title: (json['title'] ?? 'Security Alert') as String,
      description: (json['description'] ?? '') as String,
      ruleId: (json['ruleId'] ?? 'RULE-001') as String,
      eventSource: (json['eventSource'] ?? 'SIEM Engine') as String,
      sourceIp: (json['sourceIp'] ?? '0.0.0.0') as String,
      destinationIp: json['destinationIp'] as String?,
      username: json['username'] as String?,
      timestamp: ts,
      severity: (json['severity'] ?? 'Medium') as String,
      mitreTechnique: (json['mitreTechnique'] ?? 'T1110') as String,
      relatedLogs: List<String>.from(json['relatedLogs'] ?? const []),
      status: (json['status'] ?? 'New') as String,
      mlFeatures: (json['mlFeatures'] as List<dynamic>? ?? [0, 0, 0, 0, 0])
          .map((e) => (e as num).toDouble())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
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

  SecurityAlert copyWith({String? status, String? severity}) {
    return SecurityAlert(
      alertId: alertId,
      scenarioId: scenarioId,
      simulationId: simulationId,
      userId: userId,
      title: title,
      description: description,
      ruleId: ruleId,
      eventSource: eventSource,
      sourceIp: sourceIp,
      destinationIp: destinationIp,
      username: username,
      timestamp: timestamp,
      severity: severity ?? this.severity,
      mitreTechnique: mitreTechnique,
      relatedLogs: relatedLogs,
      status: status ?? this.status,
      mlFeatures: mlFeatures,
    );
  }
}
