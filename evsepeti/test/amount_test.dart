import 'package:evsepeti/data/models.dart';
import 'package:evsepeti/format/quantity.dart';
import 'package:evsepeti/products/estimate.dart';
import 'package:evsepeti/products/unit.dart';
import 'package:flutter_test/flutter_test.dart';

const ayse = Member(id: '1', name: 'Ayşe');

ShoppingItem item({double quantity = 1, Unit unit = Unit.adet, int? price}) =>
    ShoppingItem(
      id: 'a',
      name: 'Süt',
      addedBy: ayse,
      quantity: quantity,
      unit: unit,
      unitPriceKurus: price,
    );

void main() {
  test('yazılan miktar sayı ve birime çevrilir', () {
    expect(parseAmount('2'), (quantity: 2.0, unit: Unit.adet));
    expect(parseAmount('1,5 kg'), (quantity: 1.5, unit: Unit.kg));
    expect(parseAmount('500gr'), (quantity: 500.0, unit: Unit.g));
    expect(parseAmount('yarım kilo'), (quantity: 0.5, unit: Unit.kg));
    expect(parseAmount(''), (quantity: 1.0, unit: Unit.adet));
    expect(parseAmount('2 demet'), isNull);
    expect(parseAmount('0'), isNull);
  });

  test('miktar Türkçe yazılır', () {
    expect(formatQuantity(2), '2');
    expect(formatQuantity(100), '100');
    expect(formatQuantity(1.5), '1,5');
  });

  test('eski metin miktar okunur, anlaşılmayan aynen kalır', () {
    expect(storedAmount('1 kg', null), (
      quantity: 1.0,
      unit: Unit.kg,
      oldText: null,
    ));
    expect(storedAmount('2 demet', null), (
      quantity: 1.0,
      unit: Unit.adet,
      oldText: '2 demet',
    ));
    expect(storedAmount(2.5, 'lt'), (
      quantity: 2.5,
      unit: Unit.lt,
      oldText: null,
    ));
    expect(storedAmount(null, null), (
      quantity: 1.0,
      unit: Unit.adet,
      oldText: null,
    ));
  });

  test('g için fiyat kg başınadır, fiyatsız satır toplama girmez', () {
    expect(
      item(quantity: 500, unit: Unit.g, price: 24000).estimateKurus,
      12000,
    );
    expect(item().estimateKurus, isNull);
    expect(estimateLabel([item()]), 'Tahmini Toplam: ?');
    expect(
      estimateLabel([item(quantity: 2, price: 4000), item()]),
      'Tahmini Toplam: 80,00 ₺ (+1 ürün ?)',
    );
  });
}
