import 'security_event_model.dart';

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

  factory AttackScenario.fromJson(Map<String, dynamic> json) {
    final eventsJson = (json['syntheticEvents'] as List<dynamic>? ?? []);
    return AttackScenario(
      id: (json['id'] ?? json['scenarioId'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      category: (json['category'] ?? 'Brute Force') as String,
      difficulty: (json['difficulty'] ?? 'Easy') as String,
      learningObjectives:
          List<String>.from(json['learningObjectives'] ?? const []),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 5,
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 100,
      ruleId: (json['ruleId'] ?? 'RULE-GEN-01') as String,
      ruleConditionSummary:
          (json['ruleConditionSummary'] ?? 'Suspicious threshold exceeded')
              as String,
      mitreTechnique: (json['mitreTechnique'] ?? 'T1110') as String,
      defaultSeverity: (json['defaultSeverity'] ?? 'High') as String,
      expectedConclusion:
          (json['expectedConclusion'] ?? 'True Positive') as String,
      expectedResponse:
          (json['expectedResponse'] ?? 'Block Source IP') as String,
      syntheticEvents: eventsJson
          .map((e) => SecurityEvent.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      mlFeatures: (json['mlFeatures'] as List<dynamic>? ?? [0.5, 0.2, 0.0, 0.1, 0.0])
          .map((n) => (n as num).toDouble())
          .toList(),
      createdBy: (json['createdBy'] ?? 'system') as String,
      published: (json['published'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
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
}
