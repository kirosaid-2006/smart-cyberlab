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

  factory GeminiAnalysisResult.fromJson(Map<String, dynamic> json) {
    return GeminiAnalysisResult(
      incidentSummary:
          (json['incidentSummary'] ?? 'No summary returned.') as String,
      threatCategory: (json['threatCategory'] ?? 'Unknown') as String,
      suspiciousIndicators:
          List<String>.from(json['suspiciousIndicators'] ?? const []),
      riskLevel: (json['riskLevel'] ?? 'Medium') as String,
      riskScore: ((json['riskScore'] as num?)?.toInt() ?? 50).clamp(0, 100),
      mitreTechniques:
          List<String>.from(json['mitreTechniques'] ?? const []),
      investigationQuestions:
          List<String>.from(json['investigationQuestions'] ?? const []),
      recommendedSteps:
          List<String>.from(json['recommendedSteps'] ?? const []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'incidentSummary': incidentSummary,
      'threatCategory': threatCategory,
      'suspiciousIndicators': suspiciousIndicators,
      'riskLevel': riskLevel,
      'riskScore': riskScore,
      'mitreTechniques': mitreTechniques,
      'investigationQuestions': investigationQuestions,
      'recommendedSteps': recommendedSteps,
    };
  }
}
