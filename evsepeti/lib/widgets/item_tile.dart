import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_theme.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    required this.onChecked,
    required this.onDelete,
    required this.onMarket,
    this.priceLabel,
  });

  final ShoppingItem item;
  final ValueChanged<bool> onChecked;
  final VoidCallback onDelete;
  final VoidCallback onMarket;
  final String? priceLabel;

  @override
  Widget build(BuildContext context) {
    final label = priceLabel;

    return Card(
      child: ListTile(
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
            Text('${item.quantity} · ${item.addedBy.name} ekledi'),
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
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Marketi değiştir',
              onPressed: onMarket,
              icon: const Icon(Icons.storefront_outlined),
            ),
            IconButton(
              tooltip: 'Sil',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}
