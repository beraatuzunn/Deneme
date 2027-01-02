import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/home_repository.dart';
import '../data/models.dart';
import '../data/shopping_list.dart';
import '../format/date.dart';
import '../state/providers.dart';
import '../widgets/app_logo.dart';
import 'reminders_screen.dart';

class ListsScreen extends ConsumerWidget {
  const ListsScreen({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final repository = ref.watch(homeRepositoryProvider);
    final lists = switch (ref.watch(listsProvider)) {
      AsyncData(:final value) => value,
      _ => const <ShoppingList>[],
    };
    final legacy = switch (ref.watch(legacyItemsProvider)) {
      AsyncData(:final value) => value.length,
      _ => 0,
    };
    final now = DateTime.now();
    Widget card(ShoppingList list) =>
        _ListCard(key: ValueKey(list.id), list: list, homeId: session.homeId);
    List<Widget> group(String name) {
      final cards = [
        for (final list in lists)
          if (list.group(now) == name) card(list),
      ];
      if (cards.isEmpty) return const [];
      if (name == 'Geçmiş' || name == 'Arşiv') {
        return [ExpansionTile(title: Text(name), children: cards)];
      }
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
          child: Text(name, style: Theme.of(context).textTheme.titleMedium),
        ),
        ...cards,
      ];
    }

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.all(10),
          child: AppLogo(size: 36),
        ),
        title: const Text('Listeler'),
        actions: [
          IconButton(
            tooltip: 'Bildirimlerim',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const RemindersScreen()),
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
        heroTag: 'newList',
        onPressed: () async {
          final draft = await showDialog<(String, DateTime)>(
            context: context,
            builder: (_) => const _NewListDialog(),
          );
          if (draft == null) return;
          await repository.createList(
            session.homeId,
            title: draft.$1,
            date: draft.$2,
            createdBy: session.member.id,
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Yeni liste'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        children: [
          if (legacy > 0)
            Card(
              child: ListTile(
                title: Text('Eski listende $legacy ürün var'),
                subtitle: const Text('Varsayılan listeye taşımak için dokun.'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await repository.moveLegacyItems(session.homeId);
                  } on InviteException catch (e) {
                    messenger.showSnackBar(SnackBar(content: Text(e.message)));
                  }
                },
              ),
            ),
          card(ShoppingList.standard),
          for (final name in listGroups) ...group(name),
        ],
      ),
    );
  }
}

class _ListCard extends ConsumerWidget {
  const _ListCard({super.key, required this.list, required this.homeId});

  final ShoppingList list;
  final String homeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = switch (ref.watch(listItemsProvider(list.id))) {
      AsyncData(:final value) => value,
      _ => const <ShoppingItem>[],
    };
    final done = items.where((item) => item.isChecked).length;
    final ratio = items.isEmpty ? 0.0 : done / items.length;
    final isStandard = list.id == ShoppingList.defaultId;
    return Card(
      child: ListTile(
        onTap: () => ref.read(currentListProvider.notifier).set(list.id),
        title: Text(list.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                if (!isStandard) formatDate(list.date),
                '${items.length} ürün',
                '%${(ratio * 100).round()}',
                if (list.status != ListStatus.aktif) list.status.label,
              ].join(' · '),
            ),
            LinearProgressIndicator(value: ratio),
          ],
        ),
        trailing: isStandard
            ? const Icon(Icons.push_pin_outlined)
            : PopupMenuButton<ListStatus>(
                onSelected: (status) => ref
                    .read(homeRepositoryProvider)
                    .setListStatus(homeId, list.id, status),
                itemBuilder: (context) => [
                  for (final status in ListStatus.values)
                    if (status != list.status)
                      PopupMenuItem(value: status, child: Text(status.label)),
                ],
              ),
      ),
    );
  }
}

class _NewListDialog extends StatefulWidget {
  const _NewListDialog();

  @override
  State<_NewListDialog> createState() => _NewListDialogState();
}

class _NewListDialogState extends State<_NewListDialog> {
  final _title = TextEditingController();
  var _date = DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Yeni liste'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'Başlık'),
        ),
        TextButton.icon(
          icon: const Icon(Icons.event),
          label: Text(formatDate(_date)),
          onPressed: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (date != null && mounted) setState(() => _date = date);
          },
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Vazgeç'),
      ),
      TextButton(
        onPressed: () {
          final title = _title.text.trim();
          Navigator.pop(context, (
            title.isEmpty ? formatDate(_date) : title,
            _date,
          ));
        },
        child: const Text('Oluştur'),
      ),
    ],
  );
}
