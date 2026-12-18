import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/app_models.dart';
import '../widgets/app_core.dart';
import 'firebase_services.dart';

class GeminiService {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 25),
  ));
  final SecureKeyService keyService;
  GeminiService({required this.keyService});

  Future<String> _generate(String prompt, {double temp = 0.3, bool jsonMode = false}) async {
    final key = await keyService.getGeminiApiKey();
    if (key == null || key.isEmpty) {
      throw const AppFailure('Gemini API key not set. Add it in Profile → Security & API Settings.', code: 'missing_key');
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
        queryParameters: {'key': key},
        data: {
          'contents': [{'parts': [{'text': prompt}]}],
          'generationConfig': {
            'temperature': temp,
            if (jsonMode) 'responseMimeType': 'application/json',
          },
        },
      );
      final cands = res.data?['candidates'] as List<dynamic>?;
      final parts = cands?.isNotEmpty == true ? (cands!.first['content']?['parts'] as List<dynamic>?) : null;
      final text = parts?.isNotEmpty == true ? (parts!.first['text'] ?? '').toString().trim() : '';
      if (text.isEmpty) throw const AppFailure('Gemini returned an empty response.');
      return text;
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<GeminiAnalysisResult> analyzeSecurityLogs({required String title, required String rawLogs}) async {
    final logs = InputSanitizer.redactSensitiveData(rawLogs);
    final raw = await _generate(
      '''You are a SOC Analyst assistant. Analyze these sanitized logs for "$title".
Return ONLY JSON:
{"incidentSummary":"2-3 sentences","threatCategory":"Brute Force|Phishing|Suspicious Login|Privilege Escalation|Data Exfiltration|Benign","suspiciousIndicators":["..."],"riskLevel":"Low|Medium|High|Critical","riskScore":0-100,"mitreTechniques":["T1110 - Brute Force"],"investigationQuestions":["..."],"recommendedSteps":["..."]}

Logs:
$logs''',
      temp: 0.2,
      jsonMode: true,
    );
    final clean = raw.replaceAll(RegExp(r'^```json\s*|```$'), '').trim();
    return GeminiAnalysisResult.fromJson(jsonDecode(clean) as Map<String, dynamic>);
  }

  Future<String> askAssistant({required String question}) => _generate(
        'You are CYBERLAB AI Mentor helping students learn SOC analysis. Reply concisely in the user language (Arabic or English).\n\nQuestion: ${InputSanitizer.redactSensitiveData(question)}',
        temp: 0.4,
      );

  Future<String> generateIncidentReport({
    required String scenarioTitle,
    required String conclusion,
    required String responseAction,
    required String analystNotes,
    required List<String> logs,
  }) =>
      _generate(
        'Write a concise Tier-1 SOC Incident Report (Overview, Evidence, Findings, Conclusion: $conclusion, Actions: $responseAction).\n'
        'Scenario: $scenarioTitle\nNotes: ${InputSanitizer.cleanText(analystNotes, maxLength: 1000)}\n'
        'Logs:\n${InputSanitizer.redactSensitiveData(logs.take(12).join('\n'))}',
      );
}

class NvdApiService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://services.nvd.nist.gov/rest/json',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));
  final SecureKeyService keyService;
  NvdApiService({required this.keyService});

  Future<List<CveItem>> searchVulnerabilities(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];
    final key = await keyService.getNvdApiKey();
    final isCve = RegExp(r'^CVE-\d{4}-\d{4,}$', caseSensitive: false).hasMatch(clean);
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/cves/2.0',
        queryParameters: isCve ? {'cveId': clean.toUpperCase()} : {'keywordSearch': clean, 'resultsPerPage': 12},
        options: Options(headers: key != null && key.isNotEmpty ? {'apiKey': key} : null),
      );
      return (res.data?['vulnerabilities'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(CveItem.fromJson)
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }
}

class MlPrediction {
  final String predictedClass;
  final double confidence;
  final Map<String, double> probabilities;
  final Map<String, double> featureSignals;
  final String plainExplanation;
  final String recommendedAction;
  final bool isUncertain;

  const MlPrediction({
    required this.predictedClass,
    required this.confidence,
    required this.probabilities,
    required this.featureSignals,
    required this.plainExplanation,
    required this.recommendedAction,
    required this.isUncertain,
  });
}

class TfliteService {
  Interpreter? _interpreter;
  List<String> _labels = const [
    'Normal Activity',
    'Brute Force Pattern',
    'Phishing Pattern',
    'Suspicious Login',
    'Privilege Escalation / Exfil',
  ];
  static const featureLabels = ['Failed Auth Rate', 'Geo Anomaly', 'Privilege Change', 'Outbound Volume', 'Phishing Signals'];

  Future<void> _ensureLoaded() async {
    if (_interpreter != null) return;
    _interpreter = await Interpreter.fromAsset('assets/ml/soc_classifier.tflite');
    try {
      final d = jsonDecode(await rootBundle.loadString('assets/ml/labels.json')) as Map<String, dynamic>;
      _labels = List<String>.from(d['classes'] ?? _labels);
    } catch (_) {}
  }

  Future<MlPrediction> classifyFeatures(List<double> features) async {
    await _ensureLoaded();
    final input = [List<double>.generate(5, (i) => i < features.length ? features[i].clamp(0.0, 1.0) : 0.0)];
    final output = [List<double>.filled(_labels.length, 0.0)];
    _interpreter!.run(input, output);
    return buildPrediction(input.first, output.first, _labels);
  }

  static MlPrediction buildPrediction(List<double> features, List<double> probs, List<String> labels) {
    int best = 0;
    final probMap = <String, double>{};
    for (int i = 0; i < labels.length && i < probs.length; i++) {
      probMap[labels[i]] = probs[i];
      if (probs[i] > probs[best]) best = i;
    }
    final sigMap = {for (int i = 0; i < featureLabels.length && i < features.length; i++) featureLabels[i]: features[i]};
    final pred = labels[best];
    final uncertain = probs[best] < 0.55;
    final guide = uncertain
        ? (e: 'Telemetry shows mixed or weak indicators across categories (<55% confidence).', a: 'Review raw logs manually or run Gemini AI analysis.')
        : switch (pred) {
            'Brute Force Pattern' => (e: 'High concentration of repeated authentication failures typical of password guessing.', a: 'Verify successful logins, block the offending IP, and enforce MFA.'),
            'Phishing Pattern' => (e: 'Urgent credential lure keywords, spoofed URLs, or SPF/DMARC failures detected.', a: 'Do NOT click the link. Quarantine the message and reset credentials.'),
            'Suspicious Login' => (e: 'Unusual geolocation, Tor/VPN exit ASN, or impossible travel pattern detected.', a: 'Confirm travel, revoke active sessions, and force password reset.'),
            'Privilege Escalation / Exfil' => (e: 'Unexpected admin elevation, encoded scripts, or large outbound transfer detected.', a: 'Isolate the host, disable the privileged account, and escalate to Tier-2.'),
            _ => (e: 'Telemetry falls within baseline thresholds with no high-risk attack pattern.', a: 'Continue monitoring or close if verified normal.'),
          };
    return MlPrediction(
      predictedClass: pred,
      confidence: probs[best],
      probabilities: probMap,
      featureSignals: sigMap,
      plainExplanation: guide.e,
      recommendedAction: guide.a,
      isUncertain: uncertain,
    );
  }

  List<double> extractFeaturesFromText(String rawLogs) {
    final s = rawLogs.toLowerCase();
    double score(String pattern, double base, double step, double empty) {
      final hits = RegExp(pattern).allMatches(s).length;
      return hits == 0 ? empty : (base + hits * step).clamp(0.0, 1.0);
    }

    return [
      score(r'(fail|invalid|denied|unauthorized|401|403|wrong password|incorrect|auth_fail|brute)', 0.35, 0.15, 0.05),
      score(r'(frankfurt|tor|asn|impossible travel|geo=|new device|unusual location|foreign|vpn)', 0.55, 0.18, 0.10),
      score(r'(domain admins|sudo|4728|encodedcommand|privilege|admin group|powershell|root access)', 0.60, 0.18, 0.05),
      score(r'(428mb|outfile|dlp|exfil|outbound bytes|tar\.gz|dump|transfer|upload|gb)', 0.60, 0.18, 0.05),
      score(r'(spf=fail|dmarc|phish|\.xyz|urgent|verify|suspended|click here|payroll|otp|bank|login now|http://|https://)', 0.45, 0.16, 0.05),
    ];
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}

class OcrExtractionResult {
  final String text;
  final int lineCount;
  final String imagePath;
  const OcrExtractionResult({required this.text, required this.lineCount, required this.imagePath});
}

class OcrService {
  final _picker = ImagePicker();

  Future<OcrExtractionResult?> pickAndRecognizeText({required ImageSource source}) async {
    try {
      if (source == ImageSource.camera && !(await Permission.camera.request()).isGranted) {
        throw const AppFailure('Camera permission is required to scan screenshots or logs.');
      }
      final file = await _picker.pickImage(source: source, maxWidth: 1800, imageQuality: 92);
      if (file == null) return null;
      final rec = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final result = await rec.processImage(InputImage.fromFilePath(file.path));
        final lines = result.blocks.expand((b) => b.lines).map((l) => l.text.trim()).where((t) => t.isNotEmpty).toList();
        if (lines.isEmpty) throw const AppFailure('No readable text detected. Try a clearer screenshot.');
        return OcrExtractionResult(text: lines.join('\n'), lineCount: lines.length, imagePath: file.path);
      } finally {
        await rec.close();
      }
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }
}
