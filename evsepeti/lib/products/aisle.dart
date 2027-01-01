import '../summary/category.dart';

/// Market reyonu. Firestore'da [name] saklanır; sıra listedeki başlık sırasıdır.
enum Aisle {
  manav('Manav'),
  sut('Süt Ürünleri'),
  temizlik('Temizlik'),
  atistirmalik('Atıştırmalık'),
  icecek('İçecek'),
  diger('Diğer');

  const Aisle(this.label);

  final String label;

  /// Alan yoksa ya da tanınmıyorsa null.
  static Aisle? fromCode(Object? code) {
    for (final aisle in values) {
      if (aisle.name == code) return aisle;
    }
    return null;
  }
}

/// Hafızada olmayan ürün için addan tahmin (Özet'in anahtar sözcükleriyle).
Aisle guessAisle(String name) => switch (categoryOf(name)) {
  'Meyve ve sebze' => Aisle.manav,
  'Süt ve kahvaltılık' => Aisle.sut,
  'Temizlik' => Aisle.temizlik,
  'Atıştırmalık' => Aisle.atistirmalik,
  'İçecek' => Aisle.icecek,
  _ => Aisle.diger,
};
