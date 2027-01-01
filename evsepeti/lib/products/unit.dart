/// Miktar birimi. Firestore'da [name] saklanır.
enum Unit {
  adet(step: 1, divisor: 1, priceUnit: 'adet'),
  paket(step: 1, divisor: 1, priceUnit: 'paket'),
  kg(step: 0.5, divisor: 1, priceUnit: 'kg'),
  g(step: 100, divisor: 1000, priceUnit: 'kg'),
  lt(step: 0.5, divisor: 1, priceUnit: 'lt'),
  ml(step: 100, divisor: 1000, priceUnit: 'lt');

  const Unit({
    required this.step,
    required this.divisor,
    required this.priceUnit,
  });

  /// Artı/eksi düğmesinin adımı.
  final double step;

  /// Bir fiyat biriminde kaç [Unit] var (1 kg = 1000 g).
  final int divisor;

  /// Birim fiyatın yazıldığı birim: g için kg, ml için lt.
  final String priceUnit;

  /// Alan yoksa ya da tanınmıyorsa null.
  static Unit? fromCode(Object? code) {
    for (final unit in values) {
      if (unit.name == code) return unit;
    }
    return null;
  }
}
