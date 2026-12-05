import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../core/errors/app_failure.dart';

class OcrService {
  final ImagePicker _picker = ImagePicker();

  Future<String?> pickAndRecognizeText({required ImageSource source}) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (file == null) return null;

      final inputImage = InputImage.fromFilePath(file.path);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final recognized = await recognizer.processImage(inputImage);
        final text = recognized.text.trim();
        if (text.isEmpty) {
          throw const AppFailure('No readable text detected in the selected image.');
        }
        return text;
      } finally {
        await recognizer.close();
      }
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }
}
