/// Cihazdaki okumanın verdiği bir metin parçası (piksel).
class OcrPiece {
  const OcrPiece(
    this.text, {
    required this.centerX,
    required this.centerY,
    required this.height,
    this.slope = 0,
  });

  final String text;
  final double centerX;
  final double centerY;
  final double height;

  /// Metnin eğimi (dy / dx); eğik çekilen fotoğraf için.
  final double slope;
}

/// Ayrı okunan ad ve tutarı aynı satırda birleştirir.
List<String> buildRows(List<OcrPiece> pieces) {
  if (pieces.isEmpty) return const [];
  final slope = _median([for (final piece in pieces) piece.slope]);
  final height = _median([for (final piece in pieces) piece.height]);
  double level(OcrPiece piece) => piece.centerY - slope * piece.centerX;

  final sorted = [...pieces]..sort((a, b) => level(a).compareTo(level(b)));
  final rows = <List<OcrPiece>>[];
  var rowLevel = 0.0;
  for (final piece in sorted) {
    if (rows.isNotEmpty && level(piece) - rowLevel < height * 0.6) {
      rows.last.add(piece);
    } else {
      rows.add([piece]);
      rowLevel = level(piece);
    }
  }

  return [
    for (final row in rows)
      (row..sort((a, b) => a.centerX.compareTo(b.centerX)))
          .map((piece) => piece.text)
          .join(' '),
  ];
}

double _median(List<double> values) => (values..sort())[values.length ~/ 2];
