import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../format/date.dart';
import '../format/money.dart';
import '../format/text.dart';
import '../state/providers.dart';
import '../widgets/empty_state.dart';
import '../widgets/price_change.dart';
import 'price_detail_screen.dart';

class PricesScreen extends ConsumerStatefulWidget {
  const PricesScreen({super.key});

  @override
  ConsumerState<PricesScreen> createState() => _PricesScreenState();
}

class _PricesScreenState extends ConsumerState<PricesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(priceHistoryProvider);
    final query = foldTurkish(_search.text.trim());
    final found = [
      for (final product in products)
        if (foldTurkish(product.name).contains(query)) product,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Fiyatlar')),
      body: products.isEmpty
          ? const EmptyState(
              icon: Icons.sell_outlined,
              title: 'Henüz fiyat yok',
              message: 'Fiş ekledikçe ürün fiyatları burada birikecek.',
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                TextField(
                  key: const Key('productSearch'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Ürün ara',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Temizle',
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.clear),
                          ),
                  ),
                ),
                if (found.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Ürün bulunamadı.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final product in found)
                  Card(
                    child: ListTile(
                      title: Text(product.name),
                      subtitle: Text(
                        '${product.latest.market} · '
                        '${formatDate(product.latest.date)}',
                      ),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${formatKurus(product.latest.unitPriceKurus)}'
                            '${product.latest.isWeighed ? '/kg' : ''}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          PriceChange(product: product),
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PriceDetailScreen(id: product.key),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
