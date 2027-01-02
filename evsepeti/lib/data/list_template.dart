import '../format/text.dart';
import '../products/aisle.dart';
import '../products/unit.dart';
import 'models.dart';

/// Şablondaki ya da sayaçtaki bir ürün.
class TemplateItem {
  const TemplateItem({
    required this.name,
    this.quantity = 1,
    this.unit = Unit.adet,
    this.unitPriceKurus,
    this.market = '',
    this.category,
  });

  factory TemplateItem.of(ShoppingItem item) => TemplateItem(
    name: item.name,
    quantity: item.quantity,
    unit: item.unit,
    unitPriceKurus: item.unitPriceKurus,
    market: item.market,
    category: item.category,
  );

  final String name;
  final double quantity;
  final Unit unit;
  final int? unitPriceKurus;
  final String market;
  final Aisle? category;
}

class ListTemplate {
  const ListTemplate({
    required this.id,
    required this.name,
    required this.items,
  });

  final String id;
  final String name;
  final List<TemplateItem> items;
}

/// Ürünün bu evde listeye kaç kez eklendiği.
class ProductStat {
  const ProductStat({
    required this.item,
    required this.count,
    this.lastAddedAt,
  });

  /// Son eklenen hali.
  final TemplateItem item;
  final int count;
  final DateTime? lastAddedAt;
}

/// Listeden şablon satırları; aynı ad bir kez.
List<TemplateItem> templateItemsOf(Iterable<ShoppingItem> items) {
  final seen = <String>{};
  return [
    for (final item in items)
      if (seen.add(productKey(item.name))) TemplateItem.of(item),
  ];
}

/// Birleştirmede eklenecekler: listede alınmamış hali olmayanlar.
List<TemplateItem> itemsToAdd(
  Iterable<TemplateItem> template,
  Iterable<ShoppingItem> current,
) {
  final taken = {
    for (final item in current)
      if (!item.isChecked) productKey(item.name),
  };
  return [
    for (final item in template)
      if (taken.add(productKey(item.name))) item,
  ];
}
