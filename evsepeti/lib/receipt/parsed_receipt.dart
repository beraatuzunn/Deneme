/// Fişten okunan tek ürün. Paralar kuruş cinsindendir.
class ReceiptItem {
  const ReceiptItem({
    required this.name,
    required this.grossKurus,
    this.quantity = 1,
    this.isWeighed = false,
    this.discountKurus = 0,
  });

  /// Okunamadıysa boştur.
  final String name;

  /// Satırda yazan, indirimden önceki tutar.
  final int grossKurus;

  /// Adet; [isWeighed] ise kilogram.
  final double quantity;
  final bool isWeighed;
  final int discountKurus;

  int get totalKurus => grossKurus - discountKurus;
  int get unitPriceKurus => (totalKurus / quantity).round();

  ReceiptItem discounted(int kurus) => ReceiptItem(
    name: name,
    grossKurus: grossKurus,
    quantity: quantity,
    isWeighed: isWeighed,
    discountKurus: discountKurus + kurus,
  );
}

class ParsedReceipt {
  const ParsedReceipt({
    this.market,
    this.date,
    this.totalKurus,
    this.items = const [],
    this.discountKurus = 0,
  });

  final String? market;
  final DateTime? date;
  final int? totalKurus;
  final List<ReceiptItem> items;

  /// Tek bir ürüne ait olmayan sepet indirimi.
  final int discountKurus;

  int get computedKurus =>
      items.fold(0, (sum, item) => sum + item.totalKurus) - discountKurus;

  /// Fişteki toplam eksi satırların toplamı; toplam okunamadıysa null.
  int? get differenceKurus =>
      totalKurus == null ? null : totalKurus! - computedKurus;

  /// Toplam okunamadığında da true döner.
  bool get needsTotalWarning => differenceKurus != 0;
}
