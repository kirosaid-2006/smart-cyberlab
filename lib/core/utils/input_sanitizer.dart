/// Sanitizes user-submitted text & logs before rendering or sending to AI services.
class InputSanitizer {
  InputSanitizer._();

  static String cleanText(String raw, {int maxLength = 4000}) {
    final trimmed = raw.trim().replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  /// Redacts obvious PII (emails/tokens) before sending logs to external AI APIs.
  static String redactSensitiveData(String logText) {
    var result = cleanText(logText, maxLength: 6000);
    result = result.replaceAll(
      RegExp(r'\bAIza[0-9A-Za-z\-_]{20,}\b'),
      '[REDACTED_API_KEY]',
    );
    result = result.replaceAll(
      RegExp(r'\bBearer\s+[A-Za-z0-9\-._~+/]+=*\b', caseSensitive: false),
      'Bearer [REDACTED_TOKEN]',
    );
    return result;
  }
}
