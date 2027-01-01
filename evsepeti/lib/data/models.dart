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
    required this.quantity,
    required this.addedBy,
    this.isChecked = false,
    this.market = '',
  });

  final String id;
  final String name;
  final String quantity;
  final Member addedBy;
  final bool isChecked;

  /// Alınacağı market; boş: seçilmedi.
  final String market;

  ShoppingItem copyWith({bool? isChecked, String? market}) => ShoppingItem(
    id: id,
    name: name,
    quantity: quantity,
    addedBy: addedBy,
    isChecked: isChecked ?? this.isChecked,
    market: market ?? this.market,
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
  });

  final String name;

  /// Fişte okunan ad (elle eklenen satırda boş); eşleştirme için saklanır.
  final String rawName;
  final int totalKurus;
  final double quantity;
  final bool isWeighed;

  /// Ürün tanındı ya da kullanıcı seçti; değilse yine sorulur.
  final bool isMatched;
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
