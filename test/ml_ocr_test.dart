import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cyberlab/core/theme/app_theme.dart';
import 'package:cyberlab/features/ai_intel/screens/ai_intel_hub_screen.dart';
import 'package:cyberlab/providers/ai_intel_provider.dart';
import 'package:cyberlab/services/ocr_service.dart';
import 'package:cyberlab/services/tflite_service.dart';

class _FakeTfliteService extends TfliteService {
  @override
  Future<MlPrediction> classifyFeatures(List<double> features) async {
    // Deterministic softmax-like distribution driven by dominant feature
    final labels = const [
      'Normal Activity',
      'Brute Force Pattern',
      'Phishing Pattern',
      'Suspicious Login',
      'Privilege Escalation / Exfil',
    ];
    final maxFeature = features.reduce((a, b) => a > b ? a : b);
    if (maxFeature < 0.3) {
      return TfliteService.buildPrediction(
        features,
        [0.85, 0.05, 0.04, 0.03, 0.03],
        labels,
      );
    }
    if (features[4] >= features[0] && features[4] >= 0.5) {
      return TfliteService.buildPrediction(
        features,
        [0.03, 0.04, 0.88, 0.03, 0.02],
        labels,
      );
    }
    if (features[0] >= 0.5) {
      return TfliteService.buildPrediction(
        features,
        [0.02, 0.91, 0.02, 0.03, 0.02],
        labels,
      );
    }
    return TfliteService.buildPrediction(
      features,
      [0.35, 0.25, 0.15, 0.15, 0.10],
      labels,
    );
  }
}

class _FakeOcrService extends OcrService {
  @override
  Future<OcrExtractionResult?> pickAndRecognizeText({
    required ImageSource source,
  }) async {
    return const OcrExtractionResult(
      text:
          'URGENT: Your Payroll account is suspended! Verify password now at https://payr0ll-login.xyz',
      lineCount: 2,
      imagePath: 'assets/images/logo.jpg',
    );
  }
}

void main() {
  test('TFLite model binary and labels metadata exist and are valid TFL3', () {
    final modelFile = File('assets/ml/soc_classifier.tflite');
    final labelsFile = File('assets/ml/labels.json');

    expect(modelFile.existsSync(), isTrue);
    expect(labelsFile.existsSync(), isTrue);

    final bytes = modelFile.readAsBytesSync();
    expect(bytes.length, greaterThan(200));
    // TFLite FlatBuffer identifier "TFL3" sits at bytes 4..8
    expect(String.fromCharCodes(bytes.sublist(4, 8)), 'TFL3');

    final labelsJson =
        jsonDecode(labelsFile.readAsStringSync()) as Map<String, dynamic>;
    expect(labelsJson['classes'], hasLength(5));
    expect((labelsJson['validationAccuracy'] as num).toDouble(), greaterThan(0.9));
  });

  test('extractFeaturesFromText scores phishing, brute force, and normal logs accurately', () {
    final service = TfliteService();

    final brute = service.extractFeaturesFromText(
      'AUTH_FAIL invalid password attempt #10 sshd brute force unauthorized',
    );
    expect(brute[0], greaterThan(0.75));

    final phish = service.extractFeaturesFromText(
      'URGENT verify your bank OTP immediately at https://secure-pay.xyz SPF=FAIL',
    );
    expect(phish[4], greaterThan(0.8));

    final priv = service.extractFeaturesFromText(
      'EventID 4728 user added to Domain Admins after powershell -EncodedCommand',
    );
    expect(priv[2], greaterThan(0.75));

    final normal = service.extractFeaturesFromText(
      'Routine health check completed OK status 200',
    );
    expect(normal.every((v) => v <= 0.15), isTrue);
  });

  test('MlPrediction produces clear explanation and uncertainty flag', () {
    const labels = [
      'Normal Activity',
      'Brute Force Pattern',
      'Phishing Pattern',
      'Suspicious Login',
      'Privilege Escalation / Exfil',
    ];

    final certain = TfliteService.buildPrediction(
      [0.95, 0.2, 0.05, 0.05, 0.0],
      [0.02, 0.92, 0.02, 0.02, 0.02],
      labels,
    );
    expect(certain.predictedClass, 'Brute Force Pattern');
    expect(certain.isUncertain, isFalse);
    expect(certain.plainExplanation, contains('authentication failures'));
    expect(certain.recommendedAction, contains('block'));

    final uncertain = TfliteService.buildPrediction(
      [0.4, 0.4, 0.2, 0.2, 0.2],
      [0.2, 0.4, 0.2, 0.1, 0.1],
      labels,
    );
    expect(uncertain.isUncertain, isTrue);
    expect(uncertain.plainExplanation, contains('below 55%'));
  });

  testWidgets('ML + OCR tab classifies logs and OCR output cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tfliteServiceProvider.overrideWithValue(_FakeTfliteService()),
          ocrServiceProvider.overrideWithValue(_FakeOcrService()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const AiIntelHubScreen(),
        ),
      ),
    );

    await tester.tap(find.text('ML + OCR'));
    await tester.pumpAndSettle();

    // Tap Gallery OCR -> extracts phishing message -> runs TFLite automatically
    await tester.tap(find.text('Gallery OCR'));
    await tester.pumpAndSettle();

    // Scroll down in the ListView to reveal the rendered TFLite result card
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();

    expect(find.textContaining('Phishing Pattern'), findsWidgets);
    expect(find.text('Class Probabilities:'), findsOneWidget);
    expect(find.textContaining('Do NOT click the link'), findsOneWidget);
  });
}
