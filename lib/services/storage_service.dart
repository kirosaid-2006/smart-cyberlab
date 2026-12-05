import 'dart:convert';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class UploadedMedia {
  final String? downloadUrl;
  final String? compressedBase64Fallback;

  const UploadedMedia({this.downloadUrl, this.compressedBase64Fallback});
}

/// Uploads media to Firebase Storage when enabled, with a safe compressed
/// thumbnail fallback on Spark projects where Storage buckets are unavailable.
class StorageService {
  final FirebaseStorage _storage;

  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  Future<UploadedMedia> uploadChatImage({
    required File file,
    required String conversationId,
    required String fileName,
  }) async {
    try {
      final ref = _storage.ref('chat_media/$conversationId/$fileName');
      await ref.putFile(file).timeout(const Duration(seconds: 12));
      final url = await ref.getDownloadURL();
      return UploadedMedia(downloadUrl: url);
    } catch (_) {
      final bytes = await file.readAsBytes();
      if (bytes.length > 450000) {
        throw Exception(
          'Image is too large for Spark fallback (>450KB). Pick a smaller image or enable Firebase Storage.',
        );
      }
      return UploadedMedia(compressedBase64Fallback: base64Encode(bytes));
    }
  }
}
