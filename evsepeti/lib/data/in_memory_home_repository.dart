import 'dart:async';
import 'dart:math';

import '../format/text.dart';
import '../products/aisle.dart';
import '../products/product_memory.dart';
import '../products/unit.dart';
import '../reminders/reminder.dart';
import 'home_repository.dart';
import 'list_template.dart';
import 'models.dart';
import 'shopping_list.dart';

/// Geçici depo: veriler uygulama kapanınca silinir.
class InMemoryHomeRepository implements HomeRepository {
  InMemoryHomeRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const inviteLifetime = Duration(hours: 24);
  // Karışan karakterler (I, L, O, 0, 1) yok.
  static const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  final DateTime Function() _now;
  final _random = Random.secure();
  final _homes = <String, _Home>{};
  final _invites = <String, ({String homeId, DateTime expiresAt})>{};
  var _lastId = 0;

  String _newId() => '${++_lastId}';

  @override
  Future<Session> createHome(String userName) async {
    final homeId = _newId();
    _homes[homeId] = _Home();
    return _addMember(homeId, userName);
  }

  @override
  Future<Session> joinHome(String userName, String code) async {
    final invite = _invites[code.trim().toUpperCase()];
    if (invite == null) {
      throw const InviteException('Davet kodu bulunamadı.');
    }
    if (!_now().isBefore(invite.expiresAt)) {
      throw const InviteException('Davet kodunun süresi dolmuş.');
    }
    return _addMember(invite.homeId, userName);
  }

  @override
  Session? restoreSession() => null;

  @override
  Future<void> leaveHome(Session session) async {
    final home = _homes[session.homeId]!;
    home.members.removeWhere((m) => m.id == session.member.id);
    home.notify();
  }

  Session _addMember(String homeId, String userName) {
    final member = Member(id: _newId(), name: userName);
    final home = _homes[homeId]!;
    home.members.add(member);
    home.notify();
    return Session(homeId: homeId, member: member);
  }

  @override
  Future<Invite> createInvite(String homeId) async {
    final code = List.generate(
      6,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    final expiresAt = _now().add(inviteLifetime);
    _invites[code] = (homeId: homeId, expiresAt: expiresAt);
    return Invite(code: code, expiresAt: expiresAt);
  }

  @override
  Stream<List<ShoppingItem>> watchItems(String homeId, String listId) {
    final home = _homes[homeId]!;
    return _watch(home, home.itemsOf(listId));
  }

  @override
  Stream<List<Reminder>> watchReminders(String homeId, String userId) {
    final home = _homes[homeId]!;
    return _watch(home, home.reminders).map(
      (all) => [
        for (final reminder in all)
          if (reminder.createdBy == userId) reminder,
      ],
    );
  }

  @override
  Future<void> saveReminder(String homeId, Reminder reminder) async {
    final home = _homes[homeId]!;
    final saved = reminder.id.isNotEmpty
        ? reminder
        : Reminder(
            id: _newId(),
            title: reminder.title,
            createdBy: reminder.createdBy,
            type: reminder.type,
            scheduledAt: reminder.scheduledAt,
            times: reminder.times,
            recurrence: reminder.recurrence,
            isOn: reminder.isOn,
          );
    final index = home.reminders.indexWhere((r) => r.id == saved.id);
    if (index < 0) {
      home.reminders.add(saved);
    } else {
      home.reminders[index] = saved;
    }
    home.notify();
  }

  @override
  Future<void> importReminder(String homeId, Reminder reminder) =>
      saveReminder(homeId, reminder);

  @override
  Future<void> deleteReminder(String homeId, String reminderId) async {
    final home = _homes[homeId]!;
    home.reminders.removeWhere((r) => r.id == reminderId);
    home.notify();
  }

  @override
  Stream<List<Member>> watchMembers(String homeId) {
    final home = _homes[homeId]!;
    return _watch(home, home.members);
  }

  @override
  Stream<List<Receipt>> watchReceipts(String homeId) {
    final home = _homes[homeId]!;
    return _watch(home, home.receipts);
  }

  Stream<List<T>> _watch<T>(_Home home, List<T> source) =>
      Stream.multi((controller) {
        void emit() => controller.add(List<T>.unmodifiable(source));
        emit();
        final subscription = home.changes.stream.listen((_) => emit());
        // Future döndürülmez: döndürülürse widget testinde `.first` hiç bitmez.
        controller.onCancel = () {
          subscription.cancel();
        };
      });

  @override
  Future<void> addItem(
    String homeId,
    String listId, {
    required String name,
    required Member addedBy,
    double quantity = 1,
    Unit unit = Unit.adet,
    String market = '',
    Aisle category = Aisle.diger,
    int? unitPriceKurus,
  }) async {
    final home = _homes[homeId]!;
    final index = _productIndex(home, name);
    final stat = ProductStat(
      item: TemplateItem(
        name: name,
        quantity: quantity,
        unit: unit,
        market: market,
        category: category,
      ),
      count: (index < 0 ? 0 : home.products[index].count) + 1,
      lastAddedAt: _now(),
    );
    if (index < 0) {
      home.products.add(stat);
    } else {
      home.products[index] = stat;
    }
    home.itemsOf(listId).add(
      ShoppingItem(
        id: _newId(),
        name: name,
        quantity: quantity,
        unit: unit,
        unitPriceKurus: unitPriceKurus,
        addedBy: addedBy,
        market: market,
        category: category,
      ),
    );
    home.notify();
  }

  int _productIndex(_Home home, String name) {
    final key = productKey(name);
    return home.products.indexWhere((p) => productKey(p.item.name) == key);
  }

  @override
  Stream<List<ProductStat>> watchProducts(String homeId) {
    final home = _homes[homeId]!;
    return _watch(home, home.products);
  }

  @override
  Future<void> rememberAisle(String homeId, String name, Aisle category) async {
    final home = _homes[homeId]!;
    final index = _productIndex(home, name);
    final old = index < 0 ? null : home.products[index];
    final item = old?.item;
    final stat = ProductStat(
      item: TemplateItem(
        name: name,
        quantity: item?.quantity ?? 1.0,
        unit: item?.unit ?? Unit.adet,
        market: item?.market ?? '',
        category: category,
      ),
      count: old?.count ?? 0,
      lastAddedAt: old?.lastAddedAt,
    );
    if (index < 0) {
      home.products.add(stat);
    } else {
      home.products[index] = stat;
    }
    home.notify();
  }

  @override
  Stream<List<ListTemplate>> watchTemplates(String homeId) {
    final home = _homes[homeId]!;
    return _watch(home, home.templates);
  }

  @override
  Future<void> saveTemplate(
    String homeId,
    String name,
    List<TemplateItem> items,
  ) async {
    final home = _homes[homeId]!;
    home.templates.add(
      ListTemplate(id: _newId(), name: name, items: List.unmodifiable(items)),
    );
    home.notify();
  }

  @override
  Future<void> deleteTemplate(String homeId, String templateId) async {
    final home = _homes[homeId]!;
    home.templates.removeWhere((template) => template.id == templateId);
    home.notify();
  }

  @override
  Future<void> setChecked(String homeId, String listId, String itemId, bool isChecked) async {
    final home = _homes[homeId]!;
    final index = home.itemsOf(listId).indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    home.itemsOf(listId)[index] = home.itemsOf(listId)[index].copyWith(
      isChecked: isChecked,
      checkedAt: _now(),
    );
    home.notify();
  }

  @override
  Future<void> setMarket(String homeId, String listId, String itemId, String market) async {
    final home = _homes[homeId]!;
    final index = home.itemsOf(listId).indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    home.itemsOf(listId)[index] = home.itemsOf(listId)[index].copyWith(market: market);
    home.notify();
  }

  @override
  Future<void> setCategory(String homeId, String listId, String itemId, Aisle category) async {
    final home = _homes[homeId]!;
    final index = home.itemsOf(listId).indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    home.itemsOf(listId)[index] = home.itemsOf(listId)[index].copyWith(category: category);
    home.notify();
  }

  @override
  Future<void> setAmount(
    String homeId,
    String listId,
    String itemId, {
    required double quantity,
    required Unit unit,
    int? unitPriceKurus,
  }) async {
    final home = _homes[homeId]!;
    final index = home.itemsOf(listId).indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    home.itemsOf(listId)[index] = home.itemsOf(listId)[index].withAmount(
      quantity,
      unit,
      unitPriceKurus,
    );
    home.notify();
  }

  @override
  Future<void> setAssignee(String homeId, String listId, String itemId, String? userId) async {
    final home = _homes[homeId]!;
    if (userId != null && !home.members.any((m) => m.id == userId)) {
      throw const InviteException('Bu kişi evin üyesi değil.');
    }
    final index = home.itemsOf(listId).indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    home.itemsOf(listId)[index] = home.itemsOf(listId)[index].withAssignee(userId);
    home.notify();
  }

  @override
  Future<void> deleteItem(String homeId, String listId, String itemId) async {
    final home = _homes[homeId]!;
    home.itemsOf(listId).removeWhere((item) => item.id == itemId);
    home.notify();
  }

  @override
  Future<void> saveReceipt(
    String homeId,
    Receipt receipt, {
    String? listId,
  }) async {
    final home = _homes[homeId]!;
    final ids = await receiptListIds(homeId, listId);
    home.receipts.add(receipt);
    for (final id in ids) {
      final items = home.itemsOf(id);
      final bought = boughtItemIds(items, receipt);
      for (var i = 0; i < items.length; i++) {
        if (bought.contains(items[i].id)) {
          items[i] = items[i].copyWith(isChecked: true, checkedAt: _now());
        }
      }
      final aisles = receiptAisles(items, receipt);
      for (var i = 0; i < items.length; i++) {
        final aisle = aisles[items[i].id];
        if (aisle != null) items[i] = items[i].copyWith(category: aisle);
      }
    }
    home.notify();
  }

  @override
  Stream<List<ShoppingList>> watchLists(String homeId) {
    final home = _homes[homeId]!;
    return _watch(home, home.lists);
  }

  @override
  Future<void> createList(
    String homeId, {
    required String title,
    required DateTime date,
    required String createdBy,
  }) async {
    final home = _homes[homeId]!;
    home.lists.add(ShoppingList(id: _newId(), title: title, date: date));
    home.notify();
  }

  @override
  Future<void> setListStatus(
    String homeId,
    String listId,
    ListStatus status,
  ) async {
    final home = _homes[homeId]!;
    final i = home.lists.indexWhere((list) => list.id == listId);
    if (i < 0) return;
    final old = home.lists[i];
    home.lists[i] = ShoppingList(
      id: old.id,
      title: old.title,
      date: old.date,
      status: status,
    );
    home.notify();
  }

  // Bellek içi depoda eski veri yoktur.
  @override
  Stream<List<ShoppingItem>> watchLegacyItems(String homeId) =>
      Stream.value(const []);

  @override
  Future<void> moveLegacyItems(String homeId) async {}
}

class _Home {
  final lists = <ShoppingList>[];
  final _items = <String, List<ShoppingItem>>{};
  List<ShoppingItem> itemsOf(String listId) =>
      _items.putIfAbsent(listId, () => []);
  final members = <Member>[];
  final receipts = <Receipt>[];
  final products = <ProductStat>[];
  final templates = <ListTemplate>[];
  final reminders = <Reminder>[];
  final changes = StreamController<void>.broadcast();

  void notify() => changes.add(null);
}
