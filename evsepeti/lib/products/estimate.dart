import '../data/models.dart';
import '../format/money.dart';

/// Listenin üstündeki yazı. Birim fiyatı olmayan satırlar toplama girmez.
String estimateLabel(Iterable<ShoppingItem> items) {
  var total = 0;
  var priced = 0;
  var unknown = 0;
  for (final item in items) {
    final kurus = item.estimateKurus;
    if (kurus == null) {
      unknown++;
    } else {
      priced++;
      total += kurus;
    }
  }
  if (priced == 0) return 'Tahmini Toplam: ?';
  final missing = unknown == 0 ? '' : ' (+$unknown ürün ?)';
  return 'Tahmini Toplam: ${formatAmount(total)} ₺$missing';
}
