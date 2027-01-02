import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/home_repository.dart';
import '../data/models.dart';
import '../format/text.dart';
import '../products/aisle.dart';
import '../products/estimate.dart';
import '../products/price_history.dart';
import '../state/providers.dart';
import '../widgets/add_item_bar.dart';
import '../widgets/aisle_picker.dart';
import '../widgets/amount_sheet.dart';
import '../widgets/app_logo.dart';
import '../widgets/empty_state.dart';
import '../widgets/frequent_sheet.dart';
import '../widgets/item_tile.dart';
import '../widgets/market_picker.dart';
import '../widgets/template_sheet.dart';
import 'reminder_screen.dart';
import 'scan_receipt.dart';

class ListScreen extends ConsumerWidget {
  const ListScreen({super.key});

  Future<void> _showInvite(
    BuildContext context,
    WidgetRef ref,
    Session session,
  ) async {
    final Invite invite;
    try {
      invite = await ref
          .read(homeRepositoryProvider)
          .createInvite(session.homeId);
    } on InviteException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Davet kodu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(
              invite.code,
              key: const Key('inviteCode'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const Text('24 saat geçerli.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: invite.code)),
            child: const Text('Kopyala'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Evden çıkılsın mı?'),
        content: const Text('Geri dönmek için davet kodu gerekir.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Çık'),
          ),
        ],
      ),
    );
    if (leave != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(sessionProvider.notifier).leaveHome();
    } on InviteException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _copyUpdate(
    BuildContext context,
    List<ShoppingItem> items,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = [
      'EvSepeti: sepet güncellendi.',
      for (final item in items)
        if (!item.isChecked) '• ${item.name} ${item.amountLabel}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(
      const SnackBar(content: Text('Mesaj kopyalandı. Ev grubuna yapıştır.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final repository = ref.watch(homeRepositoryProvider);
    final items = ref.watch(itemsProvider);
    final prices = {
      for (final product in ref.watch(priceHistoryProvider))
        product.key: product,
    };
    final used = [
      if (items case AsyncData(:final value))
        for (final item in value) item.market,
    ];
    final shopping = ref.watch(shoppingModeProvider);
    final memory = ref.watch(productMemoryProvider);
    final collapsed = ref.watch(collapsedAislesProvider);
    final all = switch (items) {
      AsyncData(:final value) => value,
      _ => const <ShoppingItem>[],
    };
    final checked = all.where((item) => item.isChecked).length;
    final now = DateTime.now();
    String? lastPrice(ShoppingItem item) {
      final product = prices[productKey(item.name)];
      return product == null ? null : priceLabel(product.latest, now);
    }

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.all(10),
          child: AppLogo(size: 36),
        ),
        title: const Text('Liste'),
        actions: [
          IconButton(
            tooltip: 'Eve haber ver',
            onPressed: () => _copyUpdate(context, switch (items) {
              AsyncData(:final value) => value,
              _ => const [],
            }),
            icon: const Icon(Icons.campaign_outlined),
          ),
          IconButton(
            tooltip: 'Bildirimler',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ReminderScreen()),
            ),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Davet kodu',
            onPressed: () => _showInvite(context, ref, session),
            icon: const Icon(Icons.person_add_alt),
          ),
          IconButton(
            tooltip: 'Evden çık',
            onPressed: () => _confirmSignOut(context, ref),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // İki sekmede düğme var; etiketler çakışmasın.
        heroTag: 'listAddReceipt',
        onPressed: () => addReceipt(context, ref),
        icon: const Icon(Icons.receipt_long_outlined),
        label: const Text('Fiş ekle'),
      ),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Alışveriş modu'),
            value: shopping,
            onChanged: ref.read(shoppingModeProvider.notifier).set,
          ),
          if (shopping && all.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('$checked/${all.length} alındı'),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(value: checked / all.length),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: all.isEmpty
                      ? const SizedBox.shrink()
                      : Text(
                          estimateLabel(all),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                ),
                IconButton(
                  tooltip: 'Sık alınanlar',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showFrequentProducts(context),
                  icon: const Icon(Icons.history),
                ),
                IconButton(
                  tooltip: 'Şablonlar',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showTemplates(context),
                  icon: const Icon(Icons.bookmarks_outlined),
                ),
              ],
            ),
          ),
          AddItemBar(
            markets: used,
            suggestAisle: memory.aisleFor,
            onAdd: (name, quantity, unit, market, aisle) {
              // Eklenen ürün kapalı grupta kaybolmasın.
              ref.read(collapsedAislesProvider.notifier).expand((market, aisle));
              repository.addItem(
                session.homeId,
                name: name,
                quantity: quantity,
                unit: unit,
                addedBy: session.member,
                market: market,
                category: aisle,
              );
            },
          ),
          Expanded(
            child: items.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Center(child: Text('Liste yüklenemedi.')),
              data: (all) {
                if (all.isEmpty) {
                  return const EmptyState(
                    icon: Icons.shopping_basket_outlined,
                    title: 'Liste boş',
                    message: 'Evde eksik olan ürünler burada görünecek.',
                  );
                }
                // Alınmayanlar market, içinde reyona göre üstte; alınanlar altta.
                final open = all.where((item) => !item.isChecked).toList();
                final done = all.where((item) => item.isChecked).toList();
                final markets = {for (final item in open) item.market}.toList()
                  ..sort((a, b) {
                    if (a.isEmpty != b.isEmpty) return a.isEmpty ? 1 : -1;
                    return a.compareTo(b);
                  });
                final grouped = markets.any((market) => market.isNotEmpty);

                Widget header(String title) => Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                );
                Widget tile(ShoppingItem item) => ItemTile(
                  key: ValueKey(item.id),
                  item: item,
                  priceLabel: lastPrice(item),
                  isShopping: shopping,
                  onChecked: (value) =>
                      repository.setChecked(session.homeId, item.id, value),
                  onDelete: () =>
                      repository.deleteItem(session.homeId, item.id),
                  onMarket: () async {
                    final market = await pickMarket(context, used);
                    if (market == null) return;
                    await repository.setMarket(session.homeId, item.id, market);
                  },
                  onAmount: () async {
                    final amount = await editAmount(context, item);
                    if (amount == null) return;
                    await repository.setAmount(
                      session.homeId,
                      item.id,
                      quantity: amount.quantity,
                      unit: amount.unit,
                      unitPriceKurus: amount.unitPriceKurus,
                    );
                  },
                  onAisle: () async {
                    final aisle = await pickAisle(context);
                    if (aisle == null) return;
                    await repository.setCategory(
                      session.homeId,
                      item.id,
                      aisle,
                    );
                    await repository.rememberAisle(
                      session.homeId,
                      item.name,
                      aisle,
                    );
                  },
                );

                List<Widget> aisleGroup(String market, Aisle aisle) {
                  final group = [
                    for (final item in open)
                      if (item.market == market && item.aisle == aisle) item,
                  ];
                  if (group.isEmpty) return const [];
                  final isOpen = !collapsed.contains((market, aisle));
                  return [
                    InkWell(
                      onTap: () => ref
                          .read(collapsedAislesProvider.notifier)
                          .toggle((market, aisle)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isOpen ? Icons.expand_more : Icons.chevron_right,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${aisle.label} (${group.length})',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isOpen)
                      for (final item in group) tile(item),
                  ];
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                  children: [
                    for (final market in markets) ...[
                      if (grouped)
                        header(market.isEmpty ? 'Market seçilmedi' : market),
                      for (final aisle in Aisle.values)
                        ...aisleGroup(market, aisle),
                    ],
                    if (done.isNotEmpty) header('Alınanlar'),
                    for (final item in done) tile(item),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
