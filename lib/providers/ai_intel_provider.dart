import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/errors/app_failure.dart';
import '../models/cve_model.dart';
import '../models/gemini_analysis_model.dart';
import '../services/gemini_service.dart';
import '../services/nvd_api_service.dart';
import '../services/ocr_service.dart';
import '../services/tflite_service.dart';
import 'auth_provider.dart';

final geminiServiceProvider = Provider<GeminiService>((ref) {
  return GeminiService(keyService: ref.watch(secureKeyServiceProvider));
});

final nvdApiServiceProvider = Provider<NvdApiService>((ref) {
  return NvdApiService(keyService: ref.watch(secureKeyServiceProvider));
});

final tfliteServiceProvider = Provider<TfliteService>((ref) {
  final service = TfliteService();
  ref.onDispose(service.dispose);
  return service;
});

final ocrServiceProvider = Provider<OcrService>((ref) => OcrService());

class NvdSearchState {
  final bool isLoading;
  final List<CveItem> results;
  final String? error;
  final String lastQuery;

  const NvdSearchState({
    this.isLoading = false,
    this.results = const [],
    this.error,
    this.lastQuery = '',
  });
}

final nvdSearchProvider =
    NotifierProvider<NvdSearchNotifier, NvdSearchState>(NvdSearchNotifier.new);

class NvdSearchNotifier extends Notifier<NvdSearchState> {
  @override
  NvdSearchState build() => const NvdSearchState();

  Future<void> search(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return;

    state = NvdSearchState(isLoading: true, lastQuery: clean);
    try {
      final list =
          await ref.read(nvdApiServiceProvider).searchVulnerabilities(clean);
      state = NvdSearchState(results: list, lastQuery: clean);
    } catch (e) {
      state = NvdSearchState(
        error: AppFailure.fromException(e).message,
        lastQuery: clean,
      );
    }
  }

  Future<void> retry() => search(state.lastQuery);
}

class AiAnalysisState {
  final bool isLoading;
  final GeminiAnalysisResult? geminiResult;
  final MlPrediction? mlResult;
  final String? mlError;
  final String? error;

  const AiAnalysisState({
    this.isLoading = false,
    this.geminiResult,
    this.mlResult,
    this.mlError,
    this.error,
  });
}

final aiAnalysisProvider =
    NotifierProvider<AiAnalysisNotifier, AiAnalysisState>(
  AiAnalysisNotifier.new,
);

class AiAnalysisNotifier extends Notifier<AiAnalysisState> {
  @override
  AiAnalysisState build() => const AiAnalysisState();

  Future<void> runLocalMlOnly({
    required String rawLogs,
    List<double>? knownFeatures,
  }) async {
    final tflite = ref.read(tfliteServiceProvider);
    try {
      final features =
          knownFeatures ?? tflite.extractFeaturesFromText(rawLogs);
      final localMl = await tflite.classifyFeatures(features);
      state = AiAnalysisState(
        mlResult: localMl,
        geminiResult: state.geminiResult,
      );
    } catch (e) {
      state = AiAnalysisState(
        mlError: 'On-device TFLite inference error: $e',
        geminiResult: state.geminiResult,
      );
    }
  }

  Future<void> runHybridAnalysis({
    required String title,
    required String rawLogs,
    List<double>? knownFeatures,
  }) async {
    state = const AiAnalysisState(isLoading: true);
    final tflite = ref.read(tfliteServiceProvider);

    MlPrediction? localMl;
    String? mlErr;
    try {
      final features =
          knownFeatures ?? tflite.extractFeaturesFromText(rawLogs);
      localMl = await tflite.classifyFeatures(features);
    } catch (e) {
      mlErr = 'On-device TFLite inference error: $e';
    }

    try {
      final gemini = await ref
          .read(geminiServiceProvider)
          .analyzeSecurityLogs(title: title, rawLogs: rawLogs);
      state = AiAnalysisState(
        geminiResult: gemini,
        mlResult: localMl,
        mlError: mlErr,
      );
    } catch (e) {
      state = AiAnalysisState(
        mlResult: localMl,
        mlError: mlErr,
        error: AppFailure.fromException(e).message,
      );
    }
  }

  void clear() => state = const AiAnalysisState();
}
