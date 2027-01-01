import 'package:flutter/material.dart';

import '../format/text.dart';

const _knownMarkets = ['BİM', 'A101', 'ŞOK', 'Migros', 'CarrefourSA', 'File'];
const _other = '+';

/// null: vazgeçildi, boş: market yok.
Future<String?> pickMarket(BuildContext context, Iterable<String> used) async {
  final markets = {..._knownMarkets, ...used}..remove('');
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final (value, label) in [
            for (final market in markets) (market, market),
            ('', 'Market yok'),
            (_other, 'Başka market…'),
          ])
            ListTile(
              title: Text(label),
              onTap: () => Navigator.pop(context, value),
            ),
        ],
      ),
    ),
  );
  if (choice != _other) return choice;
  if (!context.mounted) return null;

  var typed = '';
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Market adı'),
      content: TextField(
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        onChanged: (value) => typed = value.trim(),
        onSubmitted: (_) => Navigator.pop(context, true),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Tamam'),
        ),
      ],
    ),
  );
  if (accepted != true || typed.isEmpty) return null;
  // "bim" yazılırsa var olan "BİM" kullanılır.
  return markets.firstWhere(
    (market) => foldTurkish(market) == foldTurkish(typed),
    orElse: () => typed,
  );
}
