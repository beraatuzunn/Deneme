import 'dart:async';

import '../products/aisle.dart';
import '../products/unit.dart';
import 'list_template.dart';
import 'models.dart';

/// Ev ve ortak liste işlemleri.
abstract interface class HomeRepository {
  Future<Session> createHome(String userName);
  Future<Session> joinHome(String userName, String code);
  Future<Invite> createInvite(String homeId);

  /// Oturumdaki hesabın kayıtlı evi; yoksa null.
  FutureOr<Session?> restoreSession();
  Future<void> leaveHome(Session session);

  Stream<List<ShoppingItem>> watchItems(String homeId);
  Future<void> addItem(
    String homeId, {
    required String name,
    required Member addedBy,
    double quantity = 1,
    Unit unit = Unit.adet,
    String market = '',
    Aisle category = Aisle.diger,
    int? unitPriceKurus,
  });
  Future<void> setChecked(String homeId, String itemId, bool isChecked);
  Future<void> setMarket(String homeId, String itemId, String market);
  Future<void> setCategory(String homeId, String itemId, Aisle category);

  /// Birim fiyat null ise silinir.
  Future<void> setAmount(
    String homeId,
    String itemId, {
    required double quantity,
    required Unit unit,
    int? unitPriceKurus,
  });

  Future<void> deleteItem(String homeId, String itemId);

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

  Stream<List<Member>> watchMembers(String homeId);
  Stream<List<Receipt>> watchReceipts(String homeId);

  /// Fişi kaydeder ve alınan liste ürünlerini işaretler.
  Future<void> saveReceipt(String homeId, Receipt receipt);
}

extension AddProduct on HomeRepository {
  /// Şablondan ya da sık alınanlardan listeye ekler.
  Future<void> addProduct(
    String homeId,
    TemplateItem item, {
    required Member addedBy,
    required Aisle category,
  }) => addItem(
    homeId,
    name: item.name,
    addedBy: addedBy,
    quantity: item.quantity,
    unit: item.unit,
    market: item.market,
    category: category,
    unitPriceKurus: item.unitPriceKurus,
  );
}

class InviteException implements Exception {
  const InviteException(this.message);

  final String message;
}
