import 'package:flutter/material.dart';

import '../format/text.dart';

/// Seçilen ya da yazılan ürün adı; vazgeçilirse null.
Future<String?> pickProduct(
  BuildContext context, {
  required String receiptName,
  required List<String> products,
}) => showDialog<String>(
  context: context,
  builder: (_) => _ProductPicker(receiptName: receiptName, products: products),
);

class _ProductPicker extends StatefulWidget {
  const _ProductPicker({required this.receiptName, required this.products});

  final String receiptName;
  final List<String> products;

  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _text.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final query = productKey(_text.text);

    return AlertDialog(
      scrollable: true,
      title: const Text('Bu hangi ürün?'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.receiptName.isNotEmpty)
              Text('Fişte: ${widget.receiptName}'),
            TextField(
              key: const Key('productSearch'),
              controller: _text,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Ürün adı'),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
            for (final product in widget.products)
              if (productKey(product).contains(query))
                ListTile(
                  title: Text(product),
                  onTap: () => Navigator.pop(context, product),
                ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Kullan')),
      ],
    );
  }
}
