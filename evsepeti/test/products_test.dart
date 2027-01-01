import 'package:evsepeti/data/models.dart';
import 'package:evsepeti/products/price_history.dart';
import 'package:evsepeti/products/product_memory.dart';
import 'package:flutter_test/flutter_test.dart';

const ayse = Member(id: '1', name: 'Ayşe');

ReceiptEntry entry(
  String name,
  int kurus, {
  String raw = '',
  double quantity = 1,
  bool isWeighed = false,
  bool isMatched = true,
}) => ReceiptEntry(
  name: name,
  rawName: raw,
  totalKurus: kurus,
  quantity: quantity,
  isWeighed: isWeighed,
  isMatched: isMatched,
);

Receipt receipt(
  DateTime date,
  List<ReceiptEntry> entries, {
  String market = 'Migros',
}) => Receipt(
  market: market,
  date: date,
  paidBy: ayse,
  totalKurus: entries.fold(0, (sum, e) => sum + e.totalKurus),
  entries: entries,
);

void main() {
  test('eşleşen fiş adı hatırlanır, yanıtsız kalan yine sorulur', () {
    final memory = ProductMemory(
      receipts: [
        receipt(DateTime(2026, 11, 1), [
          entry('Süt', 4250, raw: 'TAM YGL SÜT 1L'),
          entry('PST 500', 100, raw: 'PST 500', isMatched: false),
        ]),
      ],
    );

    expect(memory.productFor('tam ygl sut 1l'), 'Süt');
    expect(memory.productFor('PST 500'), isNull);
  });

  test('fiyat farkı, en ucuz yer ve aynı fişteki satırlar', () {
    final cheese = buildPriceHistory([
      receipt(DateTime(2026, 11, 15), [entry('Kaşar', 24000)], market: 'BİM'),
      receipt(DateTime(2026, 10, 1), [entry('Kaşar', 26000)]),
      receipt(DateTime(2026, 12, 20), [
        entry('kaşar', 25000),
        entry('Kaşar', 27000),
      ]),
    ]).single;

    expect(cheese.points.map((p) => p.unitPriceKurus), [26000, 24000, 26000]);
    expect(cheese.changeKurus, 2000);
    expect(cheese.cheapest.market, 'BİM');
  });

  test('kilo ve adet fiyatı karşılaştırılmaz', () {
    final cheese = buildPriceHistory([
      receipt(DateTime(2026, 11, 1), [entry('Kaşar', 24000)]),
      receipt(DateTime(2026, 12, 1), [
        entry('Kaşar', 20000, quantity: 0.5, isWeighed: true),
      ]),
    ]).single;

    expect(cheese.latest.unitPriceKurus, 40000);
    expect(cheese.changeKurus, isNull);
  });

  test('liste yazısı takvim ayına göre', () {
    final cheese = buildPriceHistory([
      receipt(DateTime(2026, 11, 30), [entry('Kaşar', 24000)]),
    ]).single;

    expect(
      priceLabel(cheese.latest, DateTime(2026, 12, 31)),
      'Geçen ay 240 TL',
    );
  });

  test('fişte alınan liste ürünleri bulunur', () {
    const items = [
      ShoppingItem(id: 'a', name: 'süt', quantity: '1', addedBy: ayse),
      ShoppingItem(id: 'b', name: 'Ekmek', quantity: '1', addedBy: ayse),
    ];
    final bought = receipt(DateTime(2026, 12, 1), [entry('Süt', 4250)]);

    expect(boughtItemIds(items, bought), {'a'});
  });
}
