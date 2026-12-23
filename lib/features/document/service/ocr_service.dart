import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../models/attached_document.dart';
import 'document_service.dart';

/// 100% Offline On-Device OCR Service powered by bundled ML Kit Text Recognition.
/// Extracts readable text from camera captures, receipts, whiteboards, book pages,
/// and screenshots directly on-device with zero cloud uploads.
class OcrService {
  OcrService._();

  static final OcrService instance = OcrService._();

  final ImagePicker _picker = ImagePicker();

  /// Captures or selects an image and extracts text offline into an [AttachedDocument].
  /// Returns `null` if the user cancels the picker.
  Future<AttachedDocument?> scanImageToDocument({
    required ImageSource source,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 92,
    );
    if (picked == null) return null;

    final rawText = await extractTextFromImagePath(picked.path);
    final cleanedText = normalizeOcrText(rawText);

    if (cleanedText.isEmpty) {
      throw StateError(
        'No readable text was detected in the selected image. Try a clearer, well-lit photo.',
      );
    }

    final file = File(picked.path);
    final sizeBytes = await file.exists() ? await file.length() : cleanedText.length;
    final chunks = DocumentService.instance.chunkText(cleanedText);

    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final displayName = source == ImageSource.camera
        ? 'Camera_Scan_$stamp.ocr'
        : '${_stripExtension(picked.name)}_OCR.ocr';

    return AttachedDocument(
      id: now.millisecondsSinceEpoch.toString(),
      name: displayName,
      path: picked.path,
      sizeBytes: sizeBytes,
      fullText: cleanedText,
      chunks: chunks,
    );
  }

  /// Extracts text from a local image path using offline ML Kit TextRecognizer.
  Future<String> extractTextFromImagePath(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await textRecognizer.processImage(inputImage);
      final buffer = StringBuffer();
      for (final block in recognized.blocks) {
        final blockText = block.text.trim();
        if (blockText.isNotEmpty) {
          buffer.writeln(blockText);
          buffer.writeln();
        }
      }
      return buffer.toString();
    } catch (e) {
      debugPrint('[OCR] Text recognition failed: $e');
      rethrow;
    } finally {
      await textRecognizer.close();
    }
  }

  /// Cleans noisy OCR line breaks and extra whitespace while preserving paragraphs.
  static String normalizeOcrText(String raw) {
    return raw
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static String _stripExtension(String filename) {
    final dot = filename.lastIndexOf('.');
    if (dot > 0) return filename.substring(0, dot);
    return filename;
  }
}
