import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class MlPrediction {
  final String predictedClass;
  final double confidence;
  final Map<String, double> probabilities;
  final bool isUncertain;

  const MlPrediction({
    required this.predictedClass,
    required this.confidence,
    required this.probabilities,
    required this.isUncertain,
  });
}

/// Runs real on-device TensorFlow Lite inference using assets/ml/soc_classifier.tflite.
class TfliteService {
  Interpreter? _interpreter;
  List<String> _labels = const [
    'Normal Activity',
    'Brute Force Pattern',
    'Phishing Pattern',
    'Suspicious Login',
    'Privilege Escalation / Exfil',
  ];

  Future<void> _ensureLoaded() async {
    if (_interpreter != null) return;
    _interpreter =
        await Interpreter.fromAsset('assets/ml/soc_classifier.tflite');
    try {
      final raw = await rootBundle.loadString('assets/ml/labels.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _labels = List<String>.from(decoded['classes'] ?? _labels);
    } catch (_) {}
  }

  /// Classifies a 5-element normalized SOC telemetry vector:
  /// [failedAuthRate, geoAnomaly, privilegeChange, outboundVolume, phishingUrlRisk]
  Future<MlPrediction> classifyFeatures(List<double> features) async {
    await _ensureLoaded();
    final padded = List<double>.generate(
      5,
      (i) => i < features.length ? features[i].clamp(0.0, 1.0) : 0.0,
    );

    final input = [padded];
    final output = [List<double>.filled(_labels.length, 0.0)];

    _interpreter!.run(input, output);
    final probs = output.first;

    int bestIdx = 0;
    double bestProb = probs[0];
    final map = <String, double>{};
    for (int i = 0; i < _labels.length; i++) {
      map[_labels[i]] = probs[i];
      if (probs[i] > bestProb) {
        bestProb = probs[i];
        bestIdx = i;
      }
    }

    return MlPrediction(
      predictedClass: _labels[bestIdx],
      confidence: bestProb,
      probabilities: map,
      isUncertain: bestProb < 0.55,
    );
  }

  /// Derives normalized [0..1] telemetry features from raw text logs for inference.
  List<double> extractFeaturesFromText(String rawLogs) {
    final lower = rawLogs.toLowerCase();
    final failMatches = RegExp(r'(fail|invalid|denied|unauthorized|401)')
        .allMatches(lower)
        .length;
    final failedAuthRate = (failMatches / 8.0).clamp(0.0, 1.0);

    final geoScore = (lower.contains('frankfurt') ||
            lower.contains('tor') ||
            lower.contains('asn') ||
            lower.contains('impossible travel') ||
            lower.contains('geo='))
        ? 0.90
        : 0.15;

    final privScore = (lower.contains('domain admins') ||
            lower.contains('sudo') ||
            lower.contains('4728') ||
            lower.contains('encodedcommand') ||
            lower.contains('privilege'))
        ? 0.92
        : 0.05;

    final exfilScore = (lower.contains('428mb') ||
            lower.contains('outfile') ||
            lower.contains('dlp') ||
            lower.contains('exfil') ||
            lower.contains('outbound bytes'))
        ? 0.90
        : 0.08;

    final phishScore = (lower.contains('spf=fail') ||
            lower.contains('phish') ||
            lower.contains('.xyz') ||
            lower.contains('urgent') ||
            lower.contains('verify'))
        ? 0.92
        : 0.05;

    return [failedAuthRate, geoScore, privScore, exfilScore, phishScore];
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
