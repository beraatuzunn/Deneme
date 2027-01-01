import '../data/models.dart';
import '../format/date.dart';
import '../format/money.dart';
import '../format/text.dart';

/// Bir ürünün tek fişteki birim fiyatı (adet ya da kilo başına).
class PricePoint {
  const PricePoint({
    required this.date,
    required this.market,
    required this.unitPriceKurus,
    required this.isWeighed,
    required this.receiptName,
  });

  final DateTime date;
  final String market;
  final int unitPriceKurus;
  final bool isWeighed;
  final String receiptName;
}

class ProductPrices {
  const ProductPrices({
    required this.key,
    required this.name,
    required this.points,
  });

  final String key;
  final String name;

  /// Eskiden yeniye; en az bir kayıt içerir.
  final List<PricePoint> points;

  PricePoint get latest => points.last;

  /// Son alımla aynı birimdekiler: kilo ve adet fiyatı karşılaştırılmaz.
  List<PricePoint> get comparable => [
    for (final point in points)
      if (point.isWeighed == latest.isWeighed) point,
  ];

  PricePoint? get previous {
    final same = comparable;
    return same.length < 2 ? null : same[same.length - 2];
  }

  int? get changeKurus {
    final before = previous;
    return before == null
        ? null
        : latest.unitPriceKurus - before.unitPriceKurus;
  }

  double? get changePercent {
    final change = changeKurus;
    return change == null ? null : change * 100 / previous!.unitPriceKurus;
  }

  /// Eşit fiyatta en yeni alım seçilir.
  PricePoint get cheapest =>
      comparable.reduce((a, b) => b.unitPriceKurus <= a.unitPriceKurus ? b : a);
}

/// Fişlerden ürün başına fiyat geçmişi; son alınan ürün önce.
List<ProductPrices> buildPriceHistory(List<Receipt> receipts) {
  // Aynı tarihli fişlerde kayıt sırası korunur.
  final order = [for (var i = 0; i < receipts.length; i++) i]
    ..sort((a, b) {
      final byDate = receipts[a].date.compareTo(receipts[b].date);
      return byDate != 0 ? byDate : a.compareTo(b);
    });
  final points = <String, List<PricePoint>>{};
  final names = <String, String>{};

  for (final index in order) {
    final receipt = receipts[index];
    // Aynı fişteki aynı ürün satırları birleştirilir.
    final lines =
        <(String, bool), ({int total, double quantity, String raw})>{};
    for (final entry in receipt.entries) {
      if (entry.totalKurus <= 0) continue;
      final key = productKey(entry.name);
      names[key] = entry.name;
      final old = lines[(key, entry.isWeighed)];
      lines[(key, entry.isWeighed)] = (
        total: (old?.total ?? 0) + entry.totalKurus,
        quantity: (old?.quantity ?? 0) + entry.quantity,
        raw: old?.raw ?? entry.rawName,
      );
    }
    for (final line in lines.entries) {
      points
          .putIfAbsent(line.key.$1, () => [])
          .add(
            PricePoint(
              date: receipt.date,
              market: receipt.market,
              unitPriceKurus: (line.value.total / line.value.quantity).round(),
              isWeighed: line.key.$2,
              receiptName: line.value.raw,
            ),
          );
    }
  }

  return [
    for (final product in points.entries)
      ProductPrices(
        key: product.key,
        name: names[product.key]!,
        points: product.value,
      ),
  ]..sort((a, b) {
    final byDate = b.latest.date.compareTo(a.latest.date);
    return byDate != 0 ? byDate : a.name.compareTo(b.name);
  });
}

/// Listede görünen yazı: "Geçen ay 240 TL".
String priceLabel(PricePoint point, DateTime now) =>
    '${monthsAgo(point.date, now)} '
    '${formatKurusShort(point.unitPriceKurus)}'
    '${point.isWeighed ? '/kg' : ''}';
