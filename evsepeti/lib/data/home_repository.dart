import 'dart:async';

import '../products/aisle.dart';
import '../products/unit.dart';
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

  Stream<List<Member>> watchMembers(String homeId);
  Stream<List<Receipt>> watchReceipts(String homeId);

  /// Fişi kaydeder ve alınan liste ürünlerini işaretler.
  Future<void> saveReceipt(String homeId, Receipt receipt);
}

class InviteException implements Exception {
  const InviteException(this.message);

  final String message;
}
