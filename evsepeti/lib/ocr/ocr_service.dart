import 'dart:typed_data';

import 'ocr_service_stub.dart'
    if (dart.library.io) 'ocr_service_mobile.dart'
    if (dart.library.js_interop) 'ocr_service_web.dart';

/// Okunan fişin satırları, yukarıdan aşağıya.
class OcrResult {
  const OcrResult(this.rows);

  final List<String> rows;
}

abstract interface class OcrService {
  /// [image] sıkıştırılmış fotoğraf (JPEG, PNG).
  Future<OcrResult> recognize(Uint8List image);
}

/// Telefonda ML Kit, web'de PaddleOCR; ötekinin kodu derlemeye girmez.
OcrService createOcrService() => createPlatformOcrService();
