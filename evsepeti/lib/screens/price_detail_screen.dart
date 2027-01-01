import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../format/date.dart';
import '../format/money.dart';
import '../state/providers.dart';
import '../widgets/price_change.dart';
import '../widgets/price_chart.dart';

class PriceDetailScreen extends ConsumerWidget {
  const PriceDetailScreen({super.key, required this.id});

  /// Ürün anahtarı.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref
        .watch(priceHistoryProvider)
        .where((product) => product.key == id);
    if (matches.isEmpty) return Scaffold(appBar: AppBar());

    final product = matches.first;
    final latest = product.latest;
    final cheapest = product.cheapest;
    final unit = latest.isWeighed ? '/kg' : '';
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${formatKurus(latest.unitPriceKurus)}$unit',
            style: textTheme.headlineMedium,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: PriceChange(product: product),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.savings_outlined),
              title: Text('En ucuz: ${cheapest.market}'),
              subtitle: Text(
                '${formatKurus(cheapest.unitPriceKurus)}$unit · '
                '${formatDate(cheapest.date)}',
              ),
            ),
          ),
          const SizedBox(height: 16),
          PriceChart(points: product.comparable),
          const SizedBox(height: 24),
          Text('Geçmiş', style: textTheme.titleMedium),
          for (final point in product.points.reversed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${point.market} · ${formatDate(point.date)}'),
              subtitle: point.receiptName.isEmpty
                  ? null
                  : Text(point.receiptName),
              trailing: Text(
                '${formatKurus(point.unitPriceKurus)}'
                '${point.isWeighed ? '/kg' : ''}',
              ),
            ),
        ],
      ),
    );
  }
}
