import 'package:flutter/material.dart';

import '../format/quantity.dart';
import '../products/aisle.dart';
import '../products/unit.dart';
import 'aisle_picker.dart';
import 'market_picker.dart';

class AddItemBar extends StatefulWidget {
  const AddItemBar({
    super.key,
    required this.onAdd,
    required this.markets,
    required this.suggestAisle,
  });

  final void Function(
    String name,
    double quantity,
    Unit unit,
    String market,
    Aisle aisle,
  )
  onAdd;

  /// Ada göre önerilen reyon.
  final Aisle Function(String name) suggestAisle;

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

  /// Elle seçilen reyon; her eklemeden sonra öneriye dönülür.
  Aisle? _aisle;

  Future<void> _chooseAisle() async {
    final aisle = await pickAisle(context);
    if (aisle != null && mounted) setState(() => _aisle = aisle);
  }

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
    final amount = parseAmount(_quantity.text);
    if (amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Miktarı "2", "1,5 kg" ya da "500 g" gibi yaz.'),
        ),
      );
      return;
    }
    widget.onAdd(
      name,
      amount.quantity,
      amount.unit,
      _market,
      _aisle ?? widget.suggestAisle(name),
    );
    _name.clear();
    _quantity.clear();
    setState(() => _aisle = null);
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final typed = _name.text.trim();
    final aisle =
        _aisle ?? (typed.isEmpty ? null : widget.suggestAisle(typed));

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
                  // Reyon önerisi yazdıkça güncellensin.
                  onChanged: (_) => setState(() {}),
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
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.storefront_outlined),
                label: Text(_market.isEmpty ? 'Market seç' : _market),
                onPressed: _chooseMarket,
              ),
              ActionChip(
                avatar: const Icon(Icons.category_outlined),
                label: Text(aisle?.label ?? 'Reyon seç'),
                onPressed: _chooseAisle,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
