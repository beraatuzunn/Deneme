import 'package:evsepeti/data/models.dart';
import 'package:evsepeti/products/aisle.dart';
import 'package:evsepeti/products/product_memory.dart';
import 'package:flutter_test/flutter_test.dart';

const ayse = Member(id: '1', name: 'Ayşe');

ReceiptEntry entry(String name, Aisle category, {String raw = ''}) =>
    ReceiptEntry(
      name: name,
      rawName: raw,
      totalKurus: 100,
      category: category,
    );

Receipt receipt(List<ReceiptEntry> entries) => Receipt(
  market: 'Migros',
  date: DateTime(2027),
  paidBy: ayse,
  totalKurus: 100,
  entries: entries,
);

void main() {
  test('addan reyon tahmin edilir', () {
    expect(guessAisle('Domates'), Aisle.manav);
    expect(guessAisle('Süt'), Aisle.sut);
    expect(guessAisle('Deterjan'), Aisle.temizlik);
    expect(guessAisle('Çikolata'), Aisle.atistirmalik);
    expect(guessAisle('Kola'), Aisle.icecek);
    expect(guessAisle('Pril'), Aisle.diger);
  });

  test('son seçilen reyon fiş adıyla da hatırlanır', () {
    final memory = ProductMemory(
      receipts: [
        receipt([entry('Pril', Aisle.diger)]),
        receipt([entry('Pril', Aisle.temizlik, raw: 'PRIL BLS 750')]),
      ],
    );

    expect(memory.aisleFor('pril'), Aisle.temizlik);
    expect(memory.aisleFor('PRIL BLS 750'), Aisle.temizlik);
  });

  test('reyonu olmayan eski kayıt Diğer görünür, hafızaya girmez', () {
    const items = [
      ShoppingItem(id: 'a', name: 'Domates', addedBy: ayse),
    ];

    expect(items.single.aisle, Aisle.diger);
    expect(ProductMemory(items: items).aisleFor('Domates'), Aisle.manav);
    expect(Aisle.fromCode(null), isNull);
    expect(Aisle.fromCode('bilinmeyen'), isNull);
  });
}
