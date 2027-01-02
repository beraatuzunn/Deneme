import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/home_repository.dart';
import '../data/list_template.dart';
import '../format/text.dart';
import '../data/shopping_list.dart';
import '../state/providers.dart';

/// Sık alınanlar; dokunulan ürün listeye eklenir, panel açık kalır.
Future<void> showFrequentProducts(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => const _FrequentSheet(),
    );

class _FrequentSheet extends ConsumerStatefulWidget {
  const _FrequentSheet();

  @override
  ConsumerState<_FrequentSheet> createState() => _FrequentSheetState();
}

class _FrequentSheetState extends ConsumerState<_FrequentSheet> {
  // Sıra açılışta sabitlenir: eklenen ürün parmağın altından kaymasın.
  late final List<ProductStat> _products;

  @override
  void initState() {
    super.initState();
    _products = ref.read(productMemoryProvider).frequent.take(20).toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final memory = ref.watch(productMemoryProvider);
    final open = switch (ref.watch(itemsProvider)) {
      AsyncData(:final value) => {
        for (final item in value)
          if (!item.isChecked) productKey(item.name),
      },
      _ => const <String>{},
    };
    final failed = ref.watch(productsProvider) is AsyncError;

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          const ListTile(title: Text('Sık alınanlar')),
          if (failed)
            const ListTile(title: Text('Sık alınanlar yüklenemedi.'))
          else if (_products.isEmpty)
            const ListTile(title: Text('Ürün ekledikçe burada sıralanır.')),
          for (final product in _products)
            ListTile(
              title: Text(product.item.name),
              subtitle: Text('${product.count} kez eklendi'),
              enabled: !open.contains(productKey(product.item.name)),
              trailing: open.contains(productKey(product.item.name))
                  ? const Text('Listede')
                  : const Icon(Icons.add_circle_outline),
              onTap: () {
                final category = memory.aisleFor(product.item.name);
                ref.read(collapsedAislesProvider.notifier).expand((
                  product.item.market,
                  category,
                ));
                ref
                    .read(homeRepositoryProvider)
                    .addProduct(
                      session.homeId,
                      ref.read(currentListProvider) ?? ShoppingList.defaultId,
                      product.item,
                      addedBy: session.member,
                      category: category,
                    );
              },
            ),
        ],
      ),
    );
  }
}
