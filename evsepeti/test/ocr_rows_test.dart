import 'dart:math';

import 'package:evsepeti/receipt/ocr_rows.dart';
import 'package:flutter_test/flutter_test.dart';

OcrPiece piece(String text, double x, double y, {double slope = 0}) =>
    OcrPiece(text, centerX: x, centerY: y, height: 20, slope: slope);

void main() {
  test('ayrı okunan ad ve tutar aynı satırda birleşir', () {
    final rows = buildRows([
      piece('*42,50', 500, 102),
      piece('EKMEK', 100, 130),
      piece('SÜT', 100, 100),
      piece('*10,00', 500, 131),
    ]);

    expect(rows, ['SÜT *42,50', 'EKMEK *10,00']);
  });

  test('eğik çekilen fişte satırlar karışmaz', () {
    OcrPiece tilted(String text, double x, double y) =>
        piece(text, x, y + 0.05 * x, slope: 0.05);

    final rows = buildRows([
      tilted('SÜT', 100, 100),
      tilted('*42,50', 500, 100),
      tilted('EKMEK', 100, 130),
      tilted('*10,00', 500, 130),
    ]);

    expect(rows, ['SÜT *42,50', 'EKMEK *10,00']);
  });

  test('köşelerden merkez, yükseklik ve eğim çıkar', () {
    final result = pieceFromCorners('SÜT', const [
      Point(0, 0),
      Point(100, 10),
      Point(100, 30),
      Point(0, 20),
    ]);

    expect(result.centerX, 50);
    expect(result.centerY, 15);
    expect(result.height, 20);
    expect(result.slope, 0.1);
  });
}
