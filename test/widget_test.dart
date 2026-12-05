import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cyberlab/core/utils/input_sanitizer.dart';
import 'package:cyberlab/main.dart';
import 'package:cyberlab/models/cve_model.dart';
import 'package:cyberlab/models/gemini_analysis_model.dart';
import 'package:cyberlab/models/user_model.dart';
import 'package:cyberlab/services/scenario_bank.dart';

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
        'descriptions': [
          {'lang': 'en', 'value': 'Malicious code discovered in xz utils.'},
        ],
        'metrics': {
          'cvssMetricV31': [
            {
              'cvssData': {'baseScore': 10.0, 'baseSeverity': 'CRITICAL'},
            },
          ],
        },
        'references': [
          {'url': 'https://nvd.nist.gov/vuln/detail/CVE-2024-3094'},
        ],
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
    final cleaned = InputSanitizer.redactSensitiveData(
      'Authorization: Bearer secretToken123456 key=AIzaSyDummyKey1234567890123456',
    );
    expect(cleaned.contains('secretToken123456'), isFalse);
    expect(cleaned.contains('AIzaSyDummyKey'), isFalse);
  });

  test('ScenarioBank includes all 5 mandatory synthetic attack categories', () {
    final categories =
        ScenarioBank.defaultScenarios.map((s) => s.category).toSet();
    expect(categories, containsAll([
      'Brute Force',
      'Phishing',
      'Suspicious Login',
      'Privilege Escalation',
      'Data Exfiltration',
    ]));
  });

  testWidgets('CyberLabApp renders root widget', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: CyberLabApp()),
    );
    await tester.pump();
    expect(find.byType(CyberLabApp), findsOneWidget);
  });
}
