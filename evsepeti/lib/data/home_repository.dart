import 'dart:async';

import '../products/aisle.dart';
import '../products/unit.dart';
import '../reminders/reminder.dart';
import 'list_template.dart';
import 'models.dart';
import 'shopping_list.dart';

/// Ev ve ortak liste işlemleri.
abstract interface class HomeRepository {
  Future<Session> createHome(String userName);
  Future<Session> joinHome(String userName, String code);
  Future<Invite> createInvite(String homeId);

  /// Oturumdaki hesabın kayıtlı evi; yoksa null.
  FutureOr<Session?> restoreSession();
  Future<void> leaveHome(Session session);

  Stream<List<ShoppingList>> watchLists(String homeId);
  Future<void> createList(
    String homeId, {
    required String title,
    required DateTime date,
    required String createdBy,
  });
  Future<void> setListStatus(String homeId, String listId, ListStatus status);

  /// Çoklu listeden önceki `homes/{id}/items` ürünleri.
  Stream<List<ShoppingItem>> watchLegacyItems(String homeId);
  Future<void> moveLegacyItems(String homeId);

  Stream<List<ShoppingItem>> watchItems(String homeId, String listId);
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
  });
  Future<void> setChecked(String homeId, String listId, String itemId, bool isChecked);
  Future<void> setMarket(String homeId, String listId, String itemId, String market);
  Future<void> setCategory(String homeId, String listId, String itemId, Aisle category);

  /// Birim fiyat null ise silinir.
  Future<void> setAmount(
    String homeId,
    String listId,
    String itemId, {
    required double quantity,
    required Unit unit,
    int? unitPriceKurus,
  });

  /// [userId] evin üyesi olmalı; null atamayı kaldırır.
  Future<void> setAssignee(String homeId, String listId, String itemId, String? userId);

  Future<void> deleteItem(String homeId, String listId, String itemId);

  /// Ürün sayaçları; her [addItem] sayacı bir artırır.
  Stream<List<ProductStat>> watchProducts(String homeId);

  /// Sayaçtaki reyonu günceller.
  Future<void> rememberAisle(String homeId, String name, Aisle category);

  Stream<List<ListTemplate>> watchTemplates(String homeId);
  Future<void> saveTemplate(
    String homeId,
    String name,
    List<TemplateItem> items,
  );
  Future<void> deleteTemplate(String homeId, String templateId);

  /// Yalnız [userId]'nin oluşturduğu hatırlatıcılar.
  Stream<List<Reminder>> watchReminders(String homeId, String userId);

  /// Kimliği boşsa yeni ekler, değilse üzerine yazar.
  Future<void> saveReminder(String homeId, Reminder reminder);

  /// [saveReminder] gibi, ama sunucu kabul edene kadar bekler.
  Future<void> importReminder(String homeId, Reminder reminder);
  Future<void> deleteReminder(String homeId, String reminderId);

  Stream<List<Member>> watchMembers(String homeId);
  Stream<List<Receipt>> watchReceipts(String homeId);

  /// Fişi kaydeder ve alınan liste ürünlerini işaretler.
  Future<void> saveReceipt(String homeId, Receipt receipt, {String? listId});
}

extension AddProduct on HomeRepository {
  /// Şablondan ya da sık alınanlardan listeye ekler.
  Future<void> addProduct(
    String homeId,
    String listId,
    TemplateItem item, {
    required Member addedBy,
    required Aisle category,
  }) => addItem(
    homeId,
    listId,
    name: item.name,
    addedBy: addedBy,
    quantity: item.quantity,
    unit: item.unit,
    market: item.market,
    category: category,
    unitPriceKurus: item.unitPriceKurus,
  );
}

extension ReceiptLists on HomeRepository {
  /// Fişin işaretleyeceği listeler: verilen ya da günü gelmiş aktifler.
  Future<List<String>> receiptListIds(String homeId, String? listId) async {
    if (listId != null) return [listId];
    final now = DateTime.now();
    return [
      ShoppingList.defaultId,
      for (final list in await watchLists(homeId).first)
        if (list.isDue(now)) list.id,
    ];
  }
}

class InviteException implements Exception {
  const InviteException(this.message);

  final String message;
}
