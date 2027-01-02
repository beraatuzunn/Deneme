import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_paddle_ocr_v5/flutter_paddle_ocr_v5.dart' as paddle;

import '../receipt/ocr_rows.dart';
import 'ocr_service.dart';

OcrService createPlatformOcrService() => _PaddleOcrService();

/// Bu güvenin altındaki satırlar atılır.
const _dropScore = 0.5;

/// Uzun fişte küçük yazı kaybolmasın diye varsayılandan (960) büyük.
const _maxSideLen = 1920;

/// Takılan indirme kapatılamayan bekleme penceresinde bırakmasın.
const _timeout = Duration(minutes: 3);

// PP-OCRv5 bu kütüphanede Türkçe'yi desteklemiyor (yalnız ch, en, japan);
// Türkçe harfler için PP-OCRv6 gerekiyor.
const _model = paddle.ModelSource.bundled(lang: 'tr', version: 'PP-OCRv6');

class _PaddleOcrService implements OcrService {
  Future<paddle.PaddleOcr>? _engine;

  /// Model bir kez indirilip yüklenir; hata olursa sonraki denemede yeniden.
  Future<paddle.PaddleOcr> _load() async {
    try {
      return await (_engine ??= paddle.PaddleOcr.create(source: _model))
          .timeout(_timeout);
    } catch (_) {
      _engine = null;
      rethrow;
    }
  }

  @override
  Future<OcrResult> recognize(Uint8List image) async {
    final engine = await _load();
    final lines = await engine
        .recognize(image, maxSideLen: _maxSideLen)
        .timeout(_timeout);
    return OcrResult(
      buildRows([
        for (final line in lines)
          if (line.confidence >= _dropScore && line.points.isNotEmpty)
            pieceFromCorners(line.text, [
              for (final point in line.points) Point(point.dx, point.dy),
            ]),
      ]),
    );
  }
}
