import 'package:flutter/material.dart';

import '../data/models.dart';
import '../format/money.dart';
import '../format/quantity.dart';
import '../products/unit.dart';

typedef Amount = ({double quantity, Unit unit, int? unitPriceKurus});

const _decimalKeyboard = TextInputType.numberWithOptions(decimal: true);

/// Miktar, birim ve birim fiyat paneli; null: vazgeçildi.
Future<Amount?> editAmount(BuildContext context, ShoppingItem item) =>
    showModalBottomSheet<Amount>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AmountSheet(item: item),
    );

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({required this.item});

  final ShoppingItem item;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final TextEditingController _quantity;
  late final TextEditingController _price;
  late Unit _unit;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    final price = item.unitPriceKurus;
    _unit = item.unit;
    _quantity = TextEditingController(text: formatQuantity(item.quantity));
    _price = TextEditingController(
      text: price == null ? '' : formatAmount(price),
    );
  }

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  void _step(int direction) {
    final current = parseQuantity(_quantity.text) ?? 0.0;
    final next = current + direction * _unit.step;
    if (next > 0) setState(() => _quantity.text = formatQuantity(next));
  }

  void _chooseUnit(Unit unit) {
    final value = parseQuantity(_quantity.text);
    setState(() {
      if (value != null) {
        if (unit.priceUnit == _unit.priceUnit) {
          // kg ↔ g ve lt ↔ ml: aynı miktar, başka birim.
          _quantity.text = formatQuantity(value * unit.divisor / _unit.divisor);
        } else if (unit.divisor != _unit.divisor) {
          // "1 adet" iken g seçilince "1 g" kalmasın.
          _quantity.text = formatQuantity(unit.divisor == 1 ? 1.0 : unit.step);
        }
      }
      _unit = unit;
    });
  }

  @override
  Widget build(BuildContext context) {
    final quantity = parseQuantity(_quantity.text);
    final typed = _price.text.trim();
    final price = typed.isEmpty ? null : parseKurus(typed);
    final priceValid = typed.isEmpty || price != null;
    final total = quantity == null || price == null
        ? null
        : (price * quantity / _unit.divisor).round();

    return Padding(
      // Klavye açılınca alanlar üstünde kalsın.
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.item.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Azalt',
                    onPressed: () => _step(-1),
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      key: const Key('editQuantity'),
                      controller: _quantity,
                      textAlign: TextAlign.center,
                      keyboardType: _decimalKeyboard,
                      decoration: InputDecoration(
                        labelText: 'Miktar',
                        errorText: quantity == null ? 'Geçersiz' : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Artır',
                    onPressed: () => _step(1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final unit in Unit.values)
                    ChoiceChip(
                      label: Text(unit.name),
                      selected: unit == _unit,
                      onSelected: (_) => _chooseUnit(unit),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('editPrice'),
                controller: _price,
                keyboardType: _decimalKeyboard,
                decoration: InputDecoration(
                  labelText: 'Birim fiyat (TL / ${_unit.priceUnit})',
                  helperText: 'Boş bırakılabilir.',
                  errorText: priceValid ? null : 'Geçersiz tutar',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Text('Tutar: ${total == null ? '?' : formatAmount(total)} ₺'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: quantity == null || !priceValid
                    ? null
                    : () => Navigator.pop(context, (
                        quantity: quantity,
                        unit: _unit,
                        unitPriceKurus: price,
                      )),
                child: const Text('Kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
