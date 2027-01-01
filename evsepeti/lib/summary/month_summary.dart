import 'dart:math' show min;

import '../data/models.dart';
import '../format/text.dart';
import '../products/price_history.dart';
import 'category.dart';

/// Bir ürüne ay içinde ödenen.
class ProductSpend {
  const ProductSpend({
    required this.key,
    required this.name,
    required this.isWeighed,
    required this.kurus,
    required this.quantity,
  });

  final String key;
  final String name;
  final bool isWeighed;
  final int kurus;
  final double quantity;
}

Map<String, List<T>> _grouped<T>(
  Iterable<T> all,
  String Function(T) key,
  int Function(T) amount,
) {
  final groups = <String, List<T>>{};
  for (final item in all) {
    groups.putIfAbsent(key(item), () => []).add(item);
  }
  int total(List<T> list) => list.fold(0, (sum, item) => sum + amount(item));
  return Map.fromEntries(
    groups.entries.toList()
      ..sort((a, b) => total(b.value).compareTo(total(a.value))),
  );
}

class Transfer {
  const Transfer({required this.from, required this.to, required this.kurus});

  final Member from;
  final Member to;
  final int kurus;
}

class MonthSummary {
  const MonthSummary({
    required this.totalKurus,
    required this.paid,
    required this.transfers,
    required this.increases,
    required this.decreases,
    required this.receipts,
    required this.products,
    required this.previousTotalKurus,
  });

  final List<ProductPrices> decreases;

  /// Bu ayın fişleri; yeni tarihli önce.
  final List<Receipt> receipts;

  /// En çok harcanan önce.
  final List<ProductSpend> products;
  final int previousTotalKurus;

  int get discountKurus =>
      receipts.fold(0, (sum, receipt) => sum + receipt.discountKurus);

  Map<String, List<ProductSpend>> get categories => _grouped(
    products,
    (product) => categoryOf(product.name),
    (product) => product.kurus,
  );

  Map<String, List<Receipt>> get markets => _grouped(
    receipts,
    (receipt) => receipt.market,
    (receipt) => receipt.totalKurus,
  );

  /// Fiyat değişiminin bu ay alınan miktara etkisi.
  int effectKurus(ProductPrices product) {
    var quantity = 0.0;
    for (final spend in products) {
      if (spend.key == product.key &&
          spend.isWeighed == product.latest.isWeighed) {
        quantity += spend.quantity;
      }
    }
    return ((product.changeKurus ?? 0) * quantity).round();
  }

  final int totalKurus;

  /// Her üyenin ödediği; çok ödeyen önce.
  final List<({Member member, int kurus})> paid;
  final List<Transfer> transfers;

  /// Bu ayki alımda birim fiyatı artanlar; en çok artan önce.
  final List<ProductPrices> increases;

  /// Kişi başı pay (kuruş artığı hariç).
  int get shareKurus => paid.isEmpty ? 0 : totalKurus ~/ paid.length;
}

MonthSummary buildMonthSummary({
  required List<Receipt> receipts,
  required List<Member> members,
  required DateTime month,
}) {
  bool inMonth(DateTime date) =>
      date.year == month.year && date.month == month.month;

  final people = {for (final member in members) member.id: member};
  final amounts = {for (final member in members) member.id: 0};
  var total = 0;
  for (final receipt in receipts.where((r) => inMonth(r.date))) {
    final id = receipt.paidBy.id;
    people.putIfAbsent(id, () => receipt.paidBy);
    amounts[id] = (amounts[id] ?? 0) + receipt.totalKurus;
    total += receipt.totalKurus;
  }
  final paid =
      [
        for (final member in people.values)
          (member: member, kurus: amounts[member.id]!),
      ]..sort((a, b) {
        final byAmount = b.kurus.compareTo(a.kurus);
        return byAmount != 0
            ? byAmount
            : a.member.name.compareTo(b.member.name);
      });

  // Sonraki ayların fiyatı bu ayın raporuna karışmaz.
  final end = DateTime(month.year, month.month + 1);
  final history = buildPriceHistory([
    for (final receipt in receipts)
      if (receipt.date.isBefore(end)) receipt,
  ]);
  final increases = [
    for (final product in history)
      if (inMonth(product.latest.date) && (product.changeKurus ?? 0) > 0)
        product,
  ]..sort((a, b) => b.changePercent!.compareTo(a.changePercent!));

  final decreases = [
    for (final product in history)
      if (inMonth(product.latest.date) && (product.changeKurus ?? 0) < 0)
        product,
  ]..sort((a, b) => a.changePercent!.compareTo(b.changePercent!));

  final monthly = [
    for (final receipt in receipts)
      if (inMonth(receipt.date)) receipt,
  ]..sort((a, b) => b.date.compareTo(a.date));

  final spends = <(String, bool), ProductSpend>{};
  for (final receipt in monthly) {
    for (final entry in receipt.entries) {
      final key = productKey(entry.name);
      final old = spends[(key, entry.isWeighed)];
      spends[(key, entry.isWeighed)] = ProductSpend(
        key: key,
        name: old?.name ?? entry.name,
        isWeighed: entry.isWeighed,
        kurus: (old?.kurus ?? 0) + entry.totalKurus,
        quantity: (old?.quantity ?? 0) + entry.quantity,
      );
    }
  }

  final before = DateTime(month.year, month.month - 1);
  var previousTotal = 0;
  for (final receipt in receipts) {
    if (receipt.date.year == before.year &&
        receipt.date.month == before.month) {
      previousTotal += receipt.totalKurus;
    }
  }

  return MonthSummary(
    decreases: decreases,
    receipts: monthly,
    products: spends.values.toList()
      ..sort((a, b) => b.kurus.compareTo(a.kurus)),
    previousTotalKurus: previousTotal,
    totalKurus: total,
    paid: paid,
    transfers: _settle(paid, total),
    increases: increases,
  );
}

/// Eşit bölüşüm: en borçlu, en alacaklıya öder.
List<Transfer> _settle(List<({Member member, int kurus})> paid, int total) {
  if (paid.isEmpty) return const [];
  final share = total ~/ paid.length;
  // Artan kuruşlar en çok ödeyenlerin payına eklenir.
  final extra = total % paid.length;
  final balances = [
    for (var i = 0; i < paid.length; i++)
      paid[i].kurus - share - (i < extra ? 1 : 0),
  ];

  final transfers = <Transfer>[];
  while (true) {
    var from = 0;
    var to = 0;
    for (var i = 1; i < balances.length; i++) {
      if (balances[i] < balances[from]) from = i;
      if (balances[i] > balances[to]) to = i;
    }
    if (balances[from] >= 0 || balances[to] <= 0) return transfers;

    final amount = min(-balances[from], balances[to]);
    balances[from] += amount;
    balances[to] -= amount;
    transfers.add(
      Transfer(from: paid[from].member, to: paid[to].member, kurus: amount),
    );
  }
}
