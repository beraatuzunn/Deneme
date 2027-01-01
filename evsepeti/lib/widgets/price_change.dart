import 'package:flutter/material.dart';

import '../format/money.dart';
import '../products/price_history.dart';
import '../theme/app_theme.dart';

/// Önceki alıma göre fark. Yön ikon ve işaretle de belli olur.
class PriceChange extends StatelessWidget {
  const PriceChange({super.key, required this.product});

  final ProductPrices product;

  @override
  Widget build(BuildContext context) {
    final change = product.changeKurus;
    if (change == null) return const SizedBox.shrink();
    if (change == 0) return const Text('Fiyat aynı');

    final up = change > 0;
    final percent = product.changePercent!
        .abs()
        .toStringAsFixed(1)
        .replaceAll('.', ',');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          up ? Icons.arrow_upward : Icons.arrow_downward,
          size: 14,
          color: up ? Theme.of(context).colorScheme.error : AppColors.primary,
        ),
        Text('${up ? '+' : '-'}${formatKurusShort(change.abs())} (%$percent)'),
      ],
    );
  }
}
