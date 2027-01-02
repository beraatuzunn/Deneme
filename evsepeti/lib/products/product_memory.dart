import '../data/list_template.dart';
import '../data/models.dart';
import '../format/text.dart';
import 'aisle.dart';

/// Fişteki adların hangi ürün olduğunu geçmişten hatırlar.
class ProductMemory {
  ProductMemory({
    List<Receipt> receipts = const [],
    List<ShoppingItem> items = const [],
    List<ProductStat> stats = const [],
  }) {
    _frequent
      ..addAll(stats.where((stat) => stat.count > 0))
      ..sort(_byFrequency);
    // Reyonda en düşük öncelik sayaçta: fişler ve liste üstüne yazar.
    for (final stat in stats) {
      _remember(stat.item.name, stat.item.category);
    }
    // Alınmamış liste ürünleri seçim listesinde üstte görünür.
    for (final item in [
      ...items.where((item) => !item.isChecked),
      ...items.where((item) => item.isChecked),
    ]) {
      _products.putIfAbsent(productKey(item.name), () => item.name);
    }
    // Fişler kayıt sırasıyla gelir; son yanıt geçerlidir.
    for (final receipt in receipts) {
      for (final entry in receipt.entries) {
        _remember(entry.name, entry.category);
        _remember(entry.rawName, entry.category);
        if (!entry.isMatched) continue;
        _products.putIfAbsent(productKey(entry.name), () => entry.name);
        if (entry.rawName.isNotEmpty) {
          _aliases[productKey(entry.rawName)] = entry.name;
        }
      }
    }
    // Listedeki reyon fişlerden önceliklidir: fiş kaydı onu da günceller.
    for (final item in items) {
      _remember(item.name, item.category);
    }
  }

  final _aisles = <String, Aisle>{};
  final _products = <String, String>{};
  final _aliases = <String, String>{};
  final _frequent = <ProductStat>[];

  /// Listeye en çok eklenen ürünler.
  List<ProductStat> get frequent => List.unmodifiable(_frequent);

  List<String> get products => List.unmodifiable(_products.values);

  void _remember(String name, Aisle? aisle) {
    final key = productKey(name);
    if (aisle != null && key.isNotEmpty) _aisles[key] = aisle;
  }

  /// Bu adla en son seçilen reyon; hiç yoksa addan tahmin.
  Aisle aisleFor(String name) => _aisles[productKey(name)] ?? guessAisle(name);

  /// Tanınmayan ad için null.
  String? productFor(String rawName) {
    final key = productKey(rawName);
    if (key.isEmpty) return null;
    return _aliases[key] ?? _products[key];
  }
}

/// Çok eklenen önce; eşitse son eklenen, sonra ada göre.
int _byFrequency(ProductStat a, ProductStat b) {
  if (a.count != b.count) return b.count.compareTo(a.count);
  final epoch = DateTime(0);
  final byDate = (b.lastAddedAt ?? epoch).compareTo(a.lastAddedAt ?? epoch);
  return byDate != 0 ? byDate : a.item.name.compareTo(b.item.name);
}

/// Fişteki reyonun yazılacağı liste ürünleri (kimlik → reyon).
Map<String, Aisle> receiptAisles(List<ShoppingItem> items, Receipt receipt) {
  final aisles = {
    for (final entry in receipt.entries)
      if (entry.category case final aisle?) productKey(entry.name): aisle,
  };
  return {
    for (final item in items)
      if (aisles[productKey(item.name)] case final aisle?
          when aisle != item.category)
        item.id: aisle,
  };
}

/// Fişte alınan, listede henüz işaretlenmemiş ürünler.
Set<String> boughtItemIds(List<ShoppingItem> items, Receipt receipt) {
  final bought = {for (final entry in receipt.entries) productKey(entry.name)};
  return {
    for (final item in items)
      if (!item.isChecked && bought.contains(productKey(item.name))) item.id,
  };
}
