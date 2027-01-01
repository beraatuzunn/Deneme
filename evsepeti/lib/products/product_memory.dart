import '../data/models.dart';
import '../format/text.dart';

/// Fişteki adların hangi ürün olduğunu geçmişten hatırlar.
class ProductMemory {
  ProductMemory({
    List<Receipt> receipts = const [],
    List<ShoppingItem> items = const [],
  }) {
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
        if (!entry.isMatched) continue;
        _products.putIfAbsent(productKey(entry.name), () => entry.name);
        if (entry.rawName.isNotEmpty) {
          _aliases[productKey(entry.rawName)] = entry.name;
        }
      }
    }
  }

  final _products = <String, String>{};
  final _aliases = <String, String>{};

  List<String> get products => List.unmodifiable(_products.values);

  /// Tanınmayan ad için null.
  String? productFor(String rawName) {
    final key = productKey(rawName);
    if (key.isEmpty) return null;
    return _aliases[key] ?? _products[key];
  }
}

/// Fişte alınan, listede henüz işaretlenmemiş ürünler.
Set<String> boughtItemIds(List<ShoppingItem> items, Receipt receipt) {
  final bought = {for (final entry in receipt.entries) productKey(entry.name)};
  return {
    for (final item in items)
      if (!item.isChecked && bought.contains(productKey(item.name))) item.id,
  };
}
