import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/home_repository.dart';
import '../data/list_template.dart';
import '../data/models.dart';
import '../data/shopping_list.dart';
import '../state/providers.dart';

/// Şablonlar: listeyi kaydet, şablonu listeye ekle ya da sil.
Future<void> showTemplates(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  builder: (context) => const _TemplateSheet(),
);

class _TemplateSheet extends ConsumerWidget {
  const _TemplateSheet();

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    String homeId,
    List<ShoppingItem> items,
  ) async {
    final repository = ref.read(homeRepositoryProvider);
    var typed = 'Haftalık liste';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Şablon adı'),
        content: TextFormField(
          key: const Key('templateName'),
          initialValue: typed,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (value) => typed = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, typed.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await repository.saveTemplate(homeId, name, templateItemsOf(items));
  }

  /// Şablonu listeyle birleştirir; listedekiler olduğu gibi kalır.
  Future<void> _apply(
    BuildContext context,
    WidgetRef ref,
    Session session,
    ListTemplate template,
    List<ShoppingItem> current,
  ) async {
    final repository = ref.read(homeRepositoryProvider);
    final memory = ref.read(productMemoryProvider);
    final collapsed = ref.read(collapsedAislesProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final add = itemsToAdd(template.items, current);
    final listId = ref.read(currentListProvider) ?? ShoppingList.defaultId;
    Navigator.pop(context);
    for (final item in add) {
      final category = item.category ?? memory.aisleFor(item.name);
      collapsed.expand((item.market, category));
      await repository.addProduct(
        session.homeId,
        listId,
        item,
        addedBy: session.member,
        category: category,
      );
    }
    final skipped = template.items.length - add.length;
    final message = add.isEmpty
        ? 'Ürünlerin hepsi zaten listede.'
        : skipped == 0
        ? '${add.length} ürün eklendi.'
        : '${add.length} ürün eklendi, $skipped tanesi zaten listedeydi.';
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    String homeId,
    ListTemplate template,
  ) async {
    final repository = ref.read(homeRepositoryProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('"${template.name}" silinsin mi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await repository.deleteTemplate(homeId, template.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final items = switch (ref.watch(itemsProvider)) {
      AsyncData(:final value) => value,
      _ => const <ShoppingItem>[],
    };
    final templates = ref.watch(templatesProvider);

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: const Icon(Icons.bookmark_add_outlined),
            title: const Text('Bu listeyi şablon olarak kaydet'),
            enabled: items.isNotEmpty,
            onTap: () => _save(context, ref, session.homeId, items),
          ),
          const Divider(),
          ...switch (templates) {
            AsyncData(:final value) when value.isNotEmpty => [
              for (final template in value)
                ListTile(
                  title: Text(template.name),
                  subtitle: Text('${template.items.length} ürün'),
                  onTap: () =>
                      _apply(context, ref, session, template, items),
                  trailing: IconButton(
                    tooltip: 'Şablonu sil',
                    onPressed: () =>
                        _delete(context, ref, session.homeId, template),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            ],
            AsyncData() => const [ListTile(title: Text('Henüz şablon yok.'))],
            AsyncError() => const [
              ListTile(title: Text('Şablonlar yüklenemedi.')),
            ],
            _ => const [LinearProgressIndicator()],
          },
        ],
      ),
    );
  }
}
