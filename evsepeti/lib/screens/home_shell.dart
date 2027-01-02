import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import 'list_screen.dart';
import 'lists_screen.dart';
import 'prices_screen.dart';
import 'receipts_screen.dart';
import 'summary_screen.dart';

class TabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final tabIndexProvider = NotifierProvider<TabIndexNotifier, int>(
  TabIndexNotifier.new,
);

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tabIndexProvider);

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [
          ListTab(),
          ReceiptsScreen(),
          PricesScreen(),
          SummaryScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: ref.read(tabIndexProvider.notifier).select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Liste'),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Fişler',
          ),
          NavigationDestination(
            icon: Icon(Icons.sell_outlined),
            selectedIcon: Icon(Icons.sell),
            label: 'Fiyatlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Özet',
          ),
        ],
      ),
    );
  }
}

/// Liste sekmesi: listeler ya da açık liste (alt çubuk görünür kalır).
class ListTab extends ConsumerWidget {
  const ListTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listId = ref.watch(currentListProvider);
    if (listId == null) return const ListsScreen();
    return PopScope(
      canPop: ref.watch(tabIndexProvider) != 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(currentListProvider.notifier).set(null);
      },
      child: ListScreen(listId: listId),
    );
  }
}
