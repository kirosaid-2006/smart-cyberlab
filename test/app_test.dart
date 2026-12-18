import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cyberlab/main.dart';
import 'package:cyberlab/models/app_models.dart';
import 'package:cyberlab/providers.dart';
import 'package:cyberlab/screens/ai_intel_screen.dart';
import 'package:cyberlab/services/ai_api_services.dart';
import 'package:cyberlab/services/firebase_services.dart';
import 'package:cyberlab/widgets/app_core.dart';

class _FakeTfliteService extends TfliteService {
  @override
  Future<MlPrediction> classifyFeatures(List<double> features) async {
    const labels = ['Normal Activity', 'Brute Force Pattern', 'Phishing Pattern', 'Suspicious Login', 'Privilege Escalation / Exfil'];
    if (features[4] >= features[0] && features[4] >= 0.5) {
      return TfliteService.buildPrediction(features, [0.03, 0.04, 0.88, 0.03, 0.02], labels);
    }
    return TfliteService.buildPrediction(features, [0.02, 0.91, 0.02, 0.03, 0.02], labels);
  }
}

class _FakeOcrService extends OcrService {
  @override
  Future<OcrExtractionResult?> pickAndRecognizeText({required ImageSource source}) async =>
      const OcrExtractionResult(
        text: 'URGENT: Your Payroll account is suspended! Verify password now at https://payr0ll-login.xyz',
        lineCount: 2,
        imagePath: 'assets/images/logo.jpg',
      );
}

void main() {
  test('UserModel parses role, xp, and level progression accurately', () {
    final user = UserModel.fromJson({
      'uid': 'u1',
      'fullName': 'Omar SOC',
      'email': 'omar@anu.edu.eg',
      'role': 'instructor',
      'xp': 300,
      'level': 2,
      'completedScenarios': ['scn_brute_force'],
      'averageScore': 92.5,
    });
    expect(user.isInstructor, isTrue);
    expect(user.xpForNextLevel, 500);
    expect(user.rankTitle, 'Alert Hunter');
  });

  test('CveItem.fromJson parses NIST NVD v2.0 nested JSON structure', () {
    final cve = CveItem.fromJson({
      'cve': {
        'id': 'CVE-2024-3094',
        'published': '2024-03-29T17:15:00.000',
        'sourceIdentifier': 'security@nvd.nist.gov',
        'descriptions': [{'lang': 'en', 'value': 'Malicious code discovered in xz utils.'}],
        'metrics': {'cvssMetricV31': [{'cvssData': {'baseScore': 10.0, 'baseSeverity': 'CRITICAL'}}]},
        'references': [{'url': 'https://nvd.nist.gov/vuln/detail/CVE-2024-3094'}],
      },
    });
    expect(cve.cveId, 'CVE-2024-3094');
    expect(cve.cvssScore, 10.0);
    expect(cve.cvssSeverity, 'CRITICAL');
    expect(cve.publishedDate, '2024-03-29');
  });

  test('GeminiAnalysisResult.fromJson parses structured threat fields', () {
    final res = GeminiAnalysisResult.fromJson({
      'incidentSummary': 'Repeated SSH failures detected.',
      'threatCategory': 'Brute Force',
      'suspiciousIndicators': ['185.220.101.42'],
      'riskLevel': 'Critical',
      'riskScore': 95,
      'mitreTechniques': ['T1110'],
      'investigationQuestions': ['Were any logins successful?'],
      'recommendedSteps': ['Block IP'],
    });
    expect(res.riskScore, 95);
    expect(res.threatCategory, 'Brute Force');
  });

  test('InputSanitizer redacts exposed API keys and bearer tokens', () {
    final cleaned = InputSanitizer.redactSensitiveData('Authorization: Bearer secretToken123456 key=AIzaSyDummyKey1234567890123456');
    expect(cleaned.contains('secretToken123456'), isFalse);
    expect(cleaned.contains('AIzaSyDummyKey'), isFalse);
  });

  test('ScenarioBank includes all 5 mandatory synthetic attack categories', () {
    expect(
      ScenarioBank.defaultScenarios.map((s) => s.category).toSet(),
      containsAll(['Brute Force', 'Phishing', 'Suspicious Login', 'Privilege Escalation', 'Data Exfiltration']),
    );
  });

  test('TFLite model binary and labels metadata exist and are valid TFL3', () {
    final modelFile = File('assets/ml/soc_classifier.tflite');
    final labelsFile = File('assets/ml/labels.json');
    expect(modelFile.existsSync(), isTrue);
    expect(labelsFile.existsSync(), isTrue);
    final bytes = modelFile.readAsBytesSync();
    expect(String.fromCharCodes(bytes.sublist(4, 8)), 'TFL3');
    final meta = jsonDecode(labelsFile.readAsStringSync()) as Map<String, dynamic>;
    expect(meta['classes'], hasLength(5));
    expect((meta['validationAccuracy'] as num).toDouble(), greaterThan(0.9));
  });

  test('extractFeaturesFromText scores phishing, brute force, and normal logs', () {
    final svc = TfliteService();
    expect(svc.extractFeaturesFromText('AUTH_FAIL invalid password attempt #10 sshd brute force')[0], greaterThan(0.75));
    expect(svc.extractFeaturesFromText('URGENT verify your bank OTP at https://secure-pay.xyz SPF=FAIL')[4], greaterThan(0.8));
    expect(svc.extractFeaturesFromText('EventID 4728 user added to Domain Admins powershell -EncodedCommand')[2], greaterThan(0.75));
    expect(svc.extractFeaturesFromText('Routine health check completed OK status 200').every((v) => v <= 0.15), isTrue);
  });

  test('MlPrediction produces clear explanation and uncertainty flag', () {
    const labels = ['Normal Activity', 'Brute Force Pattern', 'Phishing Pattern', 'Suspicious Login', 'Privilege Escalation / Exfil'];
    final certain = TfliteService.buildPrediction([0.95, 0.2, 0.05, 0.05, 0.0], [0.02, 0.92, 0.02, 0.02, 0.02], labels);
    expect(certain.predictedClass, 'Brute Force Pattern');
    expect(certain.isUncertain, isFalse);
    expect(certain.plainExplanation, contains('authentication failures'));
    final uncertain = TfliteService.buildPrediction([0.4, 0.4, 0.2, 0.2, 0.2], [0.2, 0.4, 0.2, 0.1, 0.1], labels);
    expect(uncertain.isUncertain, isTrue);
  });

  testWidgets('CyberLabApp renders root widget', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CyberLabApp()));
    await tester.pump();
    expect(find.byType(CyberLabApp), findsOneWidget);
  });

  testWidgets('ML + OCR tab classifies OCR phishing text cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tfliteServiceProvider.overrideWithValue(_FakeTfliteService()),
          ocrServiceProvider.overrideWithValue(_FakeOcrService()),
        ],
        child: MaterialApp(theme: AppTheme.darkTheme, home: const AiIntelHubScreen()),
      ),
    );
    await tester.tap(find.text('ML + OCR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery OCR'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.textContaining('Phishing Pattern'), findsWidgets);
    expect(find.text('Class Probabilities:'), findsOneWidget);
    expect(find.textContaining('Do NOT click the link'), findsOneWidget);
  });
}
