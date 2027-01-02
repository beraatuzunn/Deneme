import '../format/quantity.dart';
import '../products/aisle.dart';
import '../products/unit.dart';

class Member {
  const Member({required this.id, required this.name});

  final String id;
  final String name;
}

class Session {
  const Session({required this.homeId, required this.member});

  final String homeId;
  final Member member;
}

class Invite {
  const Invite({required this.code, required this.expiresAt});

  final String code;
  final DateTime expiresAt;
}

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    required this.addedBy,
    this.quantity = 1,
    this.unit = Unit.adet,
    this.unitPriceKurus,
    this.oldQuantity,
    this.isChecked = false,
    this.checkedAt,
    this.market = '',
    this.category,
    this.assignedTo,
  });

  final String id;
  final String name;
  final Member addedBy;
  final double quantity;
  final Unit unit;

  /// Bir [Unit.priceUnit] için kuruş (g'de kg, ml'de lt başına); yoksa null.
  final int? unitPriceKurus;

  /// Sayıya çevrilemeyen eski miktar yazısı; miktar düzenlenince silinir.
  final String? oldQuantity;

  String get amountLabel =>
      oldQuantity ?? '${formatQuantity(quantity)} ${unit.name}';

  /// Satırın tahmini tutarı; birim fiyat yoksa null.
  int? get estimateKurus {
    final price = unitPriceKurus;
    return price == null ? null : (price * quantity / unit.divisor).round();
  }

  final bool isChecked;

  /// İşaretlendiği an; işaretsiz ve eski kayıtlarda null.
  final DateTime? checkedAt;

  /// Alınacağı market; boş: seçilmedi.
  final String market;

  /// Reyon; eski kayıtlarda null.
  final Aisle? category;

  /// Ürünü alacak üyenin kimliği; atanmamışsa null.
  final String? assignedTo;

  /// Gösterilen reyon.
  Aisle get aisle => category ?? Aisle.diger;

  /// [checkedAt] yalnızca [isChecked] ile birlikte değişir.
  ShoppingItem copyWith({
    bool? isChecked,
    DateTime? checkedAt,
    String? market,
    Aisle? category,
  }) => ShoppingItem(
    id: id,
    name: name,
    quantity: quantity,
    unit: unit,
    unitPriceKurus: unitPriceKurus,
    oldQuantity: oldQuantity,
    addedBy: addedBy,
    isChecked: isChecked ?? this.isChecked,
    checkedAt: isChecked == null
        ? this.checkedAt
        : (isChecked ? checkedAt : null),
    market: market ?? this.market,
    category: category ?? this.category,
    assignedTo: assignedTo,
  );

  /// null atamayı kaldırır.
  ShoppingItem withAssignee(String? userId) => ShoppingItem(
    id: id,
    name: name,
    addedBy: addedBy,
    quantity: quantity,
    unit: unit,
    unitPriceKurus: unitPriceKurus,
    oldQuantity: oldQuantity,
    isChecked: isChecked,
    checkedAt: checkedAt,
    market: market,
    category: category,
    assignedTo: userId,
  );

  /// Miktar, birim ve fiyat birlikte değişir; fiyat null ise silinir.
  ShoppingItem withAmount(double quantity, Unit unit, int? unitPriceKurus) =>
      ShoppingItem(
        id: id,
        name: name,
        addedBy: addedBy,
        quantity: quantity,
        unit: unit,
        unitPriceKurus: unitPriceKurus,
        isChecked: isChecked,
        checkedAt: checkedAt,
        market: market,
        category: category,
        assignedTo: assignedTo,
      );
}

class ReceiptEntry {
  const ReceiptEntry({
    required this.name,
    required this.rawName,
    required this.totalKurus,
    this.quantity = 1,
    this.isWeighed = false,
    this.isMatched = false,
    this.category,
  });

  final String name;

  /// Fişte okunan ad (elle eklenen satırda boş); eşleştirme için saklanır.
  final String rawName;
  final int totalKurus;
  final double quantity;
  final bool isWeighed;

  /// Ürün tanındı ya da kullanıcı seçti; değilse yine sorulur.
  final bool isMatched;

  /// Reyon; eski fişlerde null.
  final Aisle? category;
}

class Receipt {
  const Receipt({
    required this.market,
    required this.date,
    required this.paidBy,
    required this.totalKurus,
    required this.entries,
    this.discountKurus = 0,
  });

  final String market;
  final DateTime date;
  final Member paidBy;
  final int totalKurus;
  final List<ReceiptEntry> entries;
  final int discountKurus;
}
