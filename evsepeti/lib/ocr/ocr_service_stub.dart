import 'dart:typed_data';

import 'ocr_service.dart';

OcrService createPlatformOcrService() => _UnsupportedOcrService();

class _UnsupportedOcrService implements OcrService {
  @override
  Future<OcrResult> recognize(Uint8List image) async =>
      throw UnsupportedError('Bu platformda fiş okuma yok.');
}
