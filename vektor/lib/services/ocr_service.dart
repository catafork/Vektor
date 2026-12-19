import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  static Future<String> extractTextFromImage(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final result = await recognizer.processImage(inputImage);
      return cleanOcrText(result.text);
    } finally {
      await recognizer.close();
    }
  }

  static String cleanOcrText(String text) {
    var cleaned = text
        .replaceAll(RegExp(r'ms\s*[-^]\s*1', caseSensitive: false), 'm/s')
        .replaceAll(RegExp(r'm\s*s\s*[-^]\s*1', caseSensitive: false), 'm/s')
        .replaceAll(RegExp(r'ms\s*[-^]\s*2', caseSensitive: false), 'm/s^2')
        .replaceAll(RegExp(r'm\s*s\s*[-^]\s*2', caseSensitive: false), 'm/s^2')
        .replaceAll('⁰', '^0')
        .replaceAll('¹', '^1')
        .replaceAll('²', '^2')
        .replaceAll('³', '^3')
        .replaceAll('⁴', '^4')
        .replaceAll('⁵', '^5')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();

    cleaned = cleaned
        .replaceAll(
          RegExp(r'm\s*/\s*s\s*\^?\s*2\b', caseSensitive: false),
          'm/s^2',
        )
        .replaceAll(RegExp(r'm\s*/\s*s\b', caseSensitive: false), 'm/s');
    return cleaned;
  }
}
