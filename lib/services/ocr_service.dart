import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/errors/app_failure.dart';

class OcrExtractionResult {
  final String text;
  final int lineCount;
  final String imagePath;

  const OcrExtractionResult({
    required this.text,
    required this.lineCount,
    required this.imagePath,
  });
}

class OcrService {
  final ImagePicker _picker = ImagePicker();

  Future<OcrExtractionResult?> pickAndRecognizeText({
    required ImageSource source,
  }) async {
    try {
      if (source == ImageSource.camera) {
        final camStatus = await Permission.camera.request();
        if (!camStatus.isGranted) {
          throw const AppFailure(
            'Camera permission is required to scan screenshots or logs.',
          );
        }
      }

      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        imageQuality: 92,
      );
      if (file == null) return null;

      return await extractTextFromPath(file.path);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<OcrExtractionResult> extractTextFromPath(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      final lines = recognized.blocks
          .expand((b) => b.lines)
          .map((l) => l.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      final cleaned = lines.join('\n').trim();
      if (cleaned.isEmpty) {
        throw const AppFailure(
          'No readable text detected. Try a clearer, well-lit screenshot.',
        );
      }
      return OcrExtractionResult(
        text: cleaned,
        lineCount: lines.length,
        imagePath: imagePath,
      );
    } finally {
      await recognizer.close();
    }
  }
}
