import 'package:flutter/material.dart';

import '../data/models.dart';
import '../format/money.dart';
import '../theme/app_theme.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    required this.onChecked,
    required this.onDelete,
    required this.onMarket,
    required this.onAisle,
    required this.onAmount,
    this.priceLabel,
    this.isShopping = false,
  });

  final ShoppingItem item;
  final ValueChanged<bool> onChecked;
  final VoidCallback onDelete;
  final VoidCallback onMarket;
  final VoidCallback onAisle;
  final VoidCallback onAmount;
  final String? priceLabel;

  /// Alışveriş modu: satıra dokunmak işaretler, yan düğmeler gizlenir.
  final bool isShopping;

  @override
  Widget build(BuildContext context) {
    final label = priceLabel;
    final kurus = item.estimateKurus;
    final estimate = kurus == null ? '?' : formatAmount(kurus);

    return Opacity(
      opacity: isShopping && item.isChecked ? 0.45 : 1,
      child: Card(
        child: ListTile(
          onTap: isShopping ? () => onChecked(!item.isChecked) : onAmount,
          leading: Checkbox(
            value: item.isChecked,
            onChanged: (value) => onChecked(value ?? false),
          ),
          title: Text(
            item.name,
            style: item.isChecked
                ? const TextStyle(decoration: TextDecoration.lineThrough)
                : null,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.amountLabel} · $estimate ₺ · ${item.addedBy.name} ekledi',
              ),
              if (label != null)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.tag,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(label),
                ),
            ],
          ),
          trailing: isShopping ? null : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PopupMenuButton<VoidCallback>(
                tooltip: 'Düzenle',
                onSelected: (action) => action(),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: onAmount,
                    child: const Text('Miktar ve fiyat'),
                  ),
                  PopupMenuItem(
                    value: onAisle,
                    child: const Text('Reyonu değiştir'),
                  ),
                  PopupMenuItem(
                    value: onMarket,
                    child: const Text('Marketi değiştir'),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'Sil',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
