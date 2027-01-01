import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../format/date.dart';
import '../format/money.dart';
import '../state/providers.dart';
import '../widgets/empty_state.dart';
import 'scan_receipt.dart';

String _summary(Receipt receipt) =>
    '${formatDate(receipt.date)} · ${receipt.paidBy.name} ödedi';

class ReceiptsScreen extends ConsumerWidget {
  const ReceiptsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fişler')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'receiptsAddReceipt',
        onPressed: () => addReceipt(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Fiş ekle'),
      ),
      body: ref
          .watch(receiptsProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Center(child: Text('Fişler yüklenemedi.')),
            data: (all) {
              if (all.isEmpty) {
                return const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Henüz fiş yok',
                  message: 'Eklediğin fişler burada görünecek.',
                );
              }
              // Yeni tarihli üstte; aynı günde son eklenen üstte.
              final order = [for (var i = 0; i < all.length; i++) i]
                ..sort((a, b) {
                  final byDate = all[b].date.compareTo(all[a].date);
                  return byDate != 0 ? byDate : b - a;
                });
              return ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                children: [
                  for (final i in order)
                    Card(
                      child: ListTile(
                        title: Text(all[i].market),
                        subtitle: Text(_summary(all[i])),
                        trailing: Text(
                          formatKurus(all[i].totalKurus),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ReceiptDetailScreen(receipt: all[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
    );
  }
}

class ReceiptDetailScreen extends StatelessWidget {
  const ReceiptDetailScreen({super.key, required this.receipt});

  final Receipt receipt;

  String _amount(ReceiptEntry entry) {
    final quantity = '${entry.quantity}'
        .replaceAll(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    return '$quantity ${entry.isWeighed ? 'kg' : 'adet'}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(receipt.market)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(_summary(receipt)),
          ),
          Card(
            child: Column(
              children: [
                for (final entry in receipt.entries)
                  ListTile(
                    title: Text(entry.name),
                    subtitle: Text(_amount(entry)),
                    trailing: Text(formatKurus(entry.totalKurus)),
                  ),
                if (receipt.discountKurus != 0)
                  ListTile(
                    title: const Text('Sepet indirimi'),
                    trailing: Text('-${formatKurus(receipt.discountKurus)}'),
                  ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Toplam'),
                  trailing: Text(
                    formatKurus(receipt.totalKurus),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
