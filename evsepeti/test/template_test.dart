import 'package:evsepeti/data/list_template.dart';
import 'package:evsepeti/data/models.dart';
import 'package:evsepeti/products/product_memory.dart';
import 'package:flutter_test/flutter_test.dart';

const ayse = Member(id: '1', name: 'Ayşe');

ShoppingItem item(String name, {bool isChecked = false}) =>
    ShoppingItem(id: name, name: name, addedBy: ayse, isChecked: isChecked);

ProductStat stat(String name, int count, int day) => ProductStat(
  item: TemplateItem(name: name),
  count: count,
  lastAddedAt: DateTime(2027, 1, day),
);

void main() {
  test('birleştirmede alınmamış ürün tekrar eklenmez', () {
    final template = templateItemsOf([
      item('Süt'),
      item('süt'),
      item('Ekmek'),
      item('Yumurta'),
    ]);
    expect(template.map((t) => t.name), ['Süt', 'Ekmek', 'Yumurta']);

    final add = itemsToAdd(template, [
      item('SÜT'),
      item('Ekmek', isChecked: true),
    ]);
    expect(add.map((t) => t.name), ['Ekmek', 'Yumurta']);
  });

  test('sık alınanlarda çok eklenen, eşitse son eklenen önce', () {
    final memory = ProductMemory(
      stats: [
        stat('Ekmek', 2, 1),
        stat('Süt', 5, 1),
        stat('Kola', 2, 3),
        stat('Eski', 0, 4),
      ],
    );

    expect(memory.frequent.map((p) => p.item.name), ['Süt', 'Kola', 'Ekmek']);
  });
}
