import 'package:flutter/material.dart';

import 'market_picker.dart';

class AddItemBar extends StatefulWidget {
  const AddItemBar({super.key, required this.onAdd, required this.markets});

  final void Function(String name, String quantity, String market) onAdd;

  /// Listede kullanılan marketler.
  final List<String> markets;

  @override
  State<AddItemBar> createState() => _AddItemBarState();
}

class _AddItemBarState extends State<AddItemBar> {
  final _name = TextEditingController();
  final _quantity = TextEditingController();
  final _nameFocus = FocusNode();

  /// Arka arkaya eklemede seçili kalır.
  String _market = '';

  Future<void> _chooseMarket() async {
    final market = await pickMarket(context, widget.markets);
    if (market != null && mounted) setState(() => _market = market);
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final quantity = _quantity.text.trim();
    widget.onAdd(name, quantity.isEmpty ? '1' : quantity, _market);
    _name.clear();
    _quantity.clear();
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  key: const Key('itemName'),
                  controller: _name,
                  focusNode: _nameFocus,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Ürün'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  key: const Key('itemQuantity'),
                  controller: _quantity,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(labelText: 'Miktar'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Ekle',
                onPressed: _submit,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          ActionChip(
            avatar: const Icon(Icons.storefront_outlined),
            label: Text(_market.isEmpty ? 'Market seç' : _market),
            onPressed: _chooseMarket,
          ),
        ],
      ),
    );
  }
}
