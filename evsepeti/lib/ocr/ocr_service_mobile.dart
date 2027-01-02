import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../receipt/ocr_rows.dart';
import 'ocr_service.dart';

OcrService createPlatformOcrService() => _MlKitOcrService();

class _MlKitOcrService implements OcrService {
  @override
  Future<OcrResult> recognize(Uint8List image) async {
    // ML Kit sıkıştırılmış baytları doğrudan almıyor; geçici dosyaya yazılır.
    // Baytlar aynen yazıldığı için fotoğrafın yön bilgisi (EXIF) korunur.
    final folder = await Directory.systemTemp.createTemp('fis');
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final file = File('${folder.path}/fis.jpg');
      await file.writeAsBytes(image, flush: true);
      final result = await recognizer.processImage(
        InputImage.fromFilePath(file.path),
      );
      return OcrResult(
        buildRows([
          for (final block in result.blocks)
            for (final line in block.lines) _toPiece(line),
        ]),
      );
    } finally {
      await recognizer.close();
      await folder.delete(recursive: true);
    }
  }

  OcrPiece _toPiece(TextLine line) {
    // Köşeler sol üstten saat yönünde gelir.
    final corners = line.cornerPoints;
    final box = line.boundingBox;
    var height = box.height;
    var slope = 0.0;
    if (corners.length == 4) {
      height = corners[0].distanceTo(corners[3]);
      final width = corners[1].x - corners[0].x;
      if (width != 0) slope = (corners[1].y - corners[0].y) / width;
    }
    return OcrPiece(
      line.text,
      centerX: box.center.dx,
      centerY: box.center.dy,
      height: height,
      slope: slope,
    );
  }
}
