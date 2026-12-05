import 'dart:convert';
import 'package:dio/dio.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/input_sanitizer.dart';
import '../models/gemini_analysis_model.dart';
import 'secure_key_service.dart';

class GeminiService {
  final Dio _dio;
  final SecureKeyService keyService;

  GeminiService({Dio? dio, required this.keyService})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 25),
              ),
            );

  static const _model = 'gemini-2.5-flash';

  Future<String> _requireKey() async {
    final key = await keyService.getGeminiApiKey();
    if (key == null || key.isEmpty) {
      throw const AppFailure(
        'Gemini API key is not configured. Add it in Profile -> Security & API Settings.',
        code: 'missing_key',
      );
    }
    return key;
  }

  Future<GeminiAnalysisResult> analyzeSecurityLogs({
    required String title,
    required String rawLogs,
  }) async {
    final apiKey = await _requireKey();
    final sanitizedLogs = InputSanitizer.redactSensitiveData(rawLogs);

    final prompt = '''
You are an AI SOC Analyst assistant inside an educational cybersecurity training app.
Analyze the following sanitized simulated security logs for "$title".
Provide helpful trainee guidance without claiming absolute certainty.
Return ONLY valid JSON matching this exact schema:
{
  "incidentSummary": "string (2-3 clear sentences)",
  "threatCategory": "string (e.g. Brute Force, Phishing, Suspicious Login, Privilege Escalation, Data Exfiltration, Benign)",
  "suspiciousIndicators": ["string"],
  "riskLevel": "Low|Medium|High|Critical",
  "riskScore": 0-100,
  "mitreTechniques": ["string (e.g. T1110 - Brute Force)"],
  "investigationQuestions": ["string (3-4 guiding questions for the trainee)"],
  "recommendedSteps": ["string (3-4 safe containment/investigation steps)"]
}

Logs:
$sanitizedLogs
''';

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
        queryParameters: {'key': apiKey},
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'temperature': 0.2,
          },
        },
      );

      final text = _extractText(response.data);
      final cleaned = text
          .replaceAll(RegExp(r'^```json\s*'), '')
          .replaceAll(RegExp(r'```$'), '')
          .trim();
      final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
      return GeminiAnalysisResult.fromJson(decoded);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<String> askAssistant({
    required String question,
    String? contextSummary,
  }) async {
    final apiKey = await _requireKey();
    final cleanQuestion = InputSanitizer.redactSensitiveData(question);
    final systemNote =
        'You are CYBERLAB AI Mentor, helping university students learn SOC analysis. Keep answers concise, accurate, defensive, and educational. Respond in the same language as the user (English or Arabic).';

    final fullPrompt = contextSummary == null
        ? '$systemNote\n\nUser Question: $cleanQuestion'
        : '$systemNote\n\nContext: $contextSummary\n\nUser Question: $cleanQuestion';

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
        queryParameters: {'key': apiKey},
        data: {
          'contents': [
            {
              'parts': [
                {'text': fullPrompt}
              ]
            }
          ],
          'generationConfig': {'temperature': 0.4},
        },
      );
      return _extractText(response.data);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<String> generateIncidentReport({
    required String scenarioTitle,
    required String conclusion,
    required String responseAction,
    required String analystNotes,
    required List<String> logs,
  }) async {
    final apiKey = await _requireKey();
    final cleanLogs = InputSanitizer.redactSensitiveData(logs.take(12).join('\n'));
    final cleanNotes = InputSanitizer.cleanText(analystNotes, maxLength: 1000);

    final prompt = '''
Generate a concise, structured Tier-1 SOC Incident Investigation Report with sections:
1. Incident Overview
2. Observed Evidence
3. Investigation Findings
4. Severity & Conclusion ($conclusion)
5. Recommended Actions ($responseAction)

Scenario: $scenarioTitle
Trainee Notes: $cleanNotes
Logs:
$cleanLogs
''';

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
        queryParameters: {'key': apiKey},
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {'temperature': 0.3},
        },
      );
      return _extractText(response.data);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  String _extractText(Map<String, dynamic>? data) {
    final candidates = data?['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw const AppFailure('Gemini returned an empty response.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw const AppFailure('Gemini response contained no text parts.');
    }
    return (parts.first['text'] ?? '').toString().trim();
  }
}
