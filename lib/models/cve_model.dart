class CveItem {
  final String cveId;
  final String description;
  final String publishedDate;
  final double? cvssScore;
  final String cvssSeverity;
  final String sourceIdentifier;
  final List<String> references;

  const CveItem({
    required this.cveId,
    required this.description,
    required this.publishedDate,
    this.cvssScore,
    required this.cvssSeverity,
    required this.sourceIdentifier,
    required this.references,
  });

  /// Parses a single NIST NVD API v2.0 vulnerability wrapper object.
  factory CveItem.fromJson(Map<String, dynamic> json) {
    final cve = (json['cve'] is Map<String, dynamic>)
        ? json['cve'] as Map<String, dynamic>
        : json;

    final descriptions = (cve['descriptions'] as List<dynamic>? ?? []);
    String desc = 'No English description available.';
    for (final item in descriptions) {
      if (item is Map && item['lang'] == 'en') {
        desc = (item['value'] ?? desc).toString();
        break;
      }
    }

    double? score;
    String severity = 'UNKNOWN';
    final metrics = cve['metrics'] as Map<String, dynamic>?;
    if (metrics != null) {
      final v31 = metrics['cvssMetricV31'] as List<dynamic>?;
      final v30 = metrics['cvssMetricV30'] as List<dynamic>?;
      final v2 = metrics['cvssMetricV2'] as List<dynamic>?;
      final selected = (v31 != null && v31.isNotEmpty)
          ? v31.first
          : (v30 != null && v30.isNotEmpty)
              ? v30.first
              : (v2 != null && v2.isNotEmpty)
                  ? v2.first
                  : null;
      if (selected is Map) {
        final cvssData = selected['cvssData'] as Map<String, dynamic>?;
        score = (cvssData?['baseScore'] as num?)?.toDouble();
        severity = (cvssData?['baseSeverity'] ??
                selected['baseSeverity'] ??
                'UNKNOWN')
            .toString()
            .toUpperCase();
      }
    }

    final refs = (cve['references'] as List<dynamic>? ?? [])
        .map((r) => (r is Map ? r['url'] : null)?.toString() ?? '')
        .where((u) => u.isNotEmpty)
        .take(3)
        .toList();

    final publishedRaw = (cve['published'] ?? '').toString();
    final publishedShort =
        publishedRaw.length >= 10 ? publishedRaw.substring(0, 10) : publishedRaw;

    return CveItem(
      cveId: (cve['id'] ?? 'CVE-UNKNOWN').toString(),
      description: desc,
      publishedDate: publishedShort,
      cvssScore: score,
      cvssSeverity: severity,
      sourceIdentifier: (cve['sourceIdentifier'] ?? 'NVD').toString(),
      references: refs,
    );
  }
}
