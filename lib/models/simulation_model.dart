import 'package:cloud_firestore/cloud_firestore.dart';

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

  factory InvestigationRecord.fromJson(Map<String, dynamic> json) {
    final raw = json['createdAt'];
    final dt = raw is Timestamp
        ? raw.toDate()
        : DateTime.tryParse(raw?.toString() ?? '') ?? DateTime.now();

    return InvestigationRecord(
      incidentId: (json['incidentId'] ?? '') as String,
      alertId: (json['alertId'] ?? '') as String,
      scenarioId: (json['scenarioId'] ?? '') as String,
      userId: (json['userId'] ?? '') as String,
      userName: (json['userName'] ?? 'Trainee') as String,
      scenarioTitle: (json['scenarioTitle'] ?? '') as String,
      category: (json['category'] ?? '') as String,
      selectedSeverity: (json['selectedSeverity'] ?? 'Medium') as String,
      conclusion: (json['conclusion'] ?? 'True Positive') as String,
      responseAction: (json['responseAction'] ?? '') as String,
      notes: (json['notes'] ?? '') as String,
      aiSummary: json['aiSummary'] as String?,
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      earnedXp: (json['earnedXp'] as num?)?.toInt() ?? 0,
      feedback: (json['feedback'] ?? '') as String,
      createdAt: dt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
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
}
