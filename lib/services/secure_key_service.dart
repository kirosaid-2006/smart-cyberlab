import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages sensitive credentials locally using hardware-backed encrypted storage.
/// Never hardcode API keys inside source files.
class SecureKeyService {
  static const _geminiKeyStorage = 'cyberlab_gemini_api_key';
  static const _nvdKeyStorage = 'cyberlab_nvd_api_key';
  static const _envDefineGemini = String.fromEnvironment('GEMINI_API_KEY');

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<String?> getGeminiApiKey() async {
    final stored = await _storage.read(key: _geminiKeyStorage);
    if (stored != null && stored.trim().isNotEmpty) {
      return stored.trim();
    }
    if (_envDefineGemini.trim().isNotEmpty) {
      return _envDefineGemini.trim();
    }
    if (dotenv.isInitialized) {
      final fromEnv = dotenv.env['GEMINI_API_KEY']?.trim();
      if (fromEnv != null &&
          fromEnv.isNotEmpty &&
          fromEnv != 'your_gemini_api_key_here') {
        return fromEnv;
      }
    }
    return null;
  }

  Future<void> saveGeminiApiKey(String apiKey) async {
    await _storage.write(key: _geminiKeyStorage, value: apiKey.trim());
  }

  Future<void> clearGeminiApiKey() async {
    await _storage.delete(key: _geminiKeyStorage);
  }

  Future<String?> getNvdApiKey() async {
    final stored = await _storage.read(key: _nvdKeyStorage);
    if (stored != null && stored.trim().isNotEmpty) return stored.trim();
    if (dotenv.isInitialized) {
      final fromEnv = dotenv.env['NVD_API_KEY']?.trim();
      if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    }
    return null;
  }

  Future<void> saveNvdApiKey(String apiKey) async {
    await _storage.write(key: _nvdKeyStorage, value: apiKey.trim());
  }
}
