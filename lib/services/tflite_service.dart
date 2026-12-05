import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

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

  static const List<String> featureLabels = [
    'Failed Auth Rate',
    'Geo Anomaly',
    'Privilege Change',
    'Outbound Volume',
    'Phishing Signals',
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

    return buildPrediction(padded, probs, _labels);
  }

  static MlPrediction buildPrediction(
    List<double> features,
    List<double> probs,
    List<String> labels,
  ) {
    int bestIdx = 0;
    double bestProb = probs[0];
    final probMap = <String, double>{};
    for (int i = 0; i < labels.length && i < probs.length; i++) {
      probMap[labels[i]] = probs[i];
      if (probs[i] > bestProb) {
        bestProb = probs[i];
        bestIdx = i;
      }
    }

    final signalMap = <String, double>{};
    for (int i = 0; i < featureLabels.length && i < features.length; i++) {
      signalMap[featureLabels[i]] = features[i];
    }

    final predicted = labels[bestIdx];
    final uncertain = bestProb < 0.55;
    final guidance = explainClass(predicted, uncertain);

    return MlPrediction(
      predictedClass: predicted,
      confidence: bestProb,
      probabilities: probMap,
      featureSignals: signalMap,
      plainExplanation: guidance.explanation,
      recommendedAction: guidance.action,
      isUncertain: uncertain,
    );
  }

  static ({String explanation, String action}) explainClass(
    String predictedClass,
    bool uncertain,
  ) {
    if (uncertain) {
      return (
        explanation:
            'The telemetry shows mixed or weak indicators across multiple categories, so local ML confidence is below 55%.',
        action:
            'Inspect raw logs manually or run Gemini AI analysis for deeper context.',
      );
    }

    switch (predictedClass) {
      case 'Brute Force Pattern':
        return (
          explanation:
              'High concentration of repeated authentication failures detected from a source IP, typical of automated password guessing.',
          action:
              'Verify if any login succeeded, block the offending IP in firewall, and enforce MFA.',
        );
      case 'Phishing Pattern':
        return (
          explanation:
              'Message or log contains urgent credential lure keywords, spoofed/unusual URLs, or email authentication (SPF/DMARC) failures.',
          action:
              'Do NOT click the link. Quarantine the message and reset affected user credentials.',
        );
      case 'Suspicious Login':
        return (
          explanation:
              'Unusual geographic location, Tor/VPN exit ASN, or impossible travel pattern detected on a valid account.',
          action:
              'Confirm travel with the user, revoke active sessions, and force a password reset.',
        );
      case 'Privilege Escalation / Exfil':
        return (
          explanation:
              'Unexpected administrative group elevation, encoded script execution, or large outbound data transfer detected.',
          action:
              'Isolate the host immediately, disable the privileged account, and escalate to Tier-2.',
        );
      default:
        return (
          explanation:
              'Telemetry features fall within baseline thresholds with no high-risk attack pattern detected.',
          action:
              'Continue normal monitoring; close alert if corroborated by baseline activity.',
        );
    }
  }

  /// Derives normalized [0..1] telemetry features from raw logs or OCR text.
  List<double> extractFeaturesFromText(String rawLogs) {
    final lower = rawLogs.toLowerCase();

    final failMatches = RegExp(
      r'(fail|invalid|denied|unauthorized|401|403|wrong password|incorrect|auth_fail|brute)',
    ).allMatches(lower).length;
    final failedAuthRate =
        failMatches == 0 ? 0.05 : (0.35 + (failMatches * 0.15)).clamp(0.0, 1.0);

    final geoHits = RegExp(
      r'(frankfurt|tor|asn|impossible travel|geo=|new device|unusual location|foreign|vpn)',
    ).allMatches(lower).length;
    final geoScore =
        geoHits == 0 ? 0.10 : (0.55 + (geoHits * 0.18)).clamp(0.0, 1.0);

    final privHits = RegExp(
      r'(domain admins|sudo|4728|encodedcommand|privilege|admin group|powershell|root access)',
    ).allMatches(lower).length;
    final privScore =
        privHits == 0 ? 0.05 : (0.60 + (privHits * 0.18)).clamp(0.0, 1.0);

    final exfilHits = RegExp(
      r'(428mb|outfile|dlp|exfil|outbound bytes|tar\.gz|dump|transfer|upload|gb)',
    ).allMatches(lower).length;
    final exfilScore =
        exfilHits == 0 ? 0.05 : (0.60 + (exfilHits * 0.18)).clamp(0.0, 1.0);

    final phishHits = RegExp(
      r'(spf=fail|dmarc|phish|\.xyz|urgent|verify|suspended|click here|payroll|otp|bank|login now|http://|https://)',
    ).allMatches(lower).length;
    final phishScore =
        phishHits == 0 ? 0.05 : (0.45 + (phishHits * 0.16)).clamp(0.0, 1.0);

    return [failedAuthRate, geoScore, privScore, exfilScore, phishScore];
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
