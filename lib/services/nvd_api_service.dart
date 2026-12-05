import 'package:dio/dio.dart';
import '../core/errors/app_failure.dart';
import '../models/cve_model.dart';
import 'secure_key_service.dart';

/// Live Threat Intelligence client querying the official NIST NVD API v2.0.
class NvdApiService {
  final Dio _dio;
  final SecureKeyService keyService;

  NvdApiService({Dio? dio, required this.keyService})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://services.nvd.nist.gov/rest/json',
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  Future<List<CveItem>> searchVulnerabilities(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];

    final nvdKey = await keyService.getNvdApiKey();
    final isExactCve = RegExp(r'^CVE-\d{4}-\d{4,}$', caseSensitive: false)
        .hasMatch(clean);

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/cves/2.0',
        queryParameters: isExactCve
            ? {'cveId': clean.toUpperCase()}
            : {'keywordSearch': clean, 'resultsPerPage': 12},
        options: Options(
          headers: nvdKey != null && nvdKey.isNotEmpty
              ? {'apiKey': nvdKey}
              : null,
        ),
      );

      final vulns = response.data?['vulnerabilities'] as List<dynamic>? ?? [];
      return vulns
          .whereType<Map<String, dynamic>>()
          .map(CveItem.fromJson)
          .toList();
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }
}
