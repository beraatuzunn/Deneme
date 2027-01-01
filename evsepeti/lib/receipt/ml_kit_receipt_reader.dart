import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import 'ocr_rows.dart';
import 'receipt_reader.dart';

class MlKitReceiptReader implements ReceiptReader {
  @override
  Future<String?> pickImage({required bool fromCamera}) async {
    final file = await ImagePicker().pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    );
    return file?.path;
  }

  @override
  Future<List<String>> readRows(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return buildRows([
        for (final block in result.blocks)
          for (final line in block.lines) _toPiece(line),
      ]);
    } finally {
      await recognizer.close();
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
