import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../format/quantity.dart';
import '../format/text.dart';
import '../products/aisle.dart';
import '../products/product_memory.dart';
import '../products/unit.dart';
import 'home_repository.dart';
import 'list_template.dart';
import 'models.dart';

typedef _Json = Map<String, dynamic>;

/// Veriler Firestore'da; erişim kuralları `firestore.rules` içinde.
class FirestoreHomeRepository implements HomeRepository {
  static const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  final _random = Random.secure();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  DocumentReference<_Json> get _user => _db.collection('users').doc(_uid);
  DocumentReference<_Json> _home(String id) => _db.collection('homes').doc(id);
  CollectionReference<_Json> _sub(String homeId, String name) =>
      _home(homeId).collection(name);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const InviteException('Sunucuya ulaşılamadı. İnterneti kontrol et.');
    } on FirebaseException catch (e) {
      throw InviteException('Sunucu hatası (${e.code}).');
    }
  }

  @override
  Future<Session?> restoreSession() => _guard(() async {
    final homeId = (await _user.get()).data()?['homeId'] as String?;
    if (homeId == null) return null;
    final data = (await _sub(homeId, 'members').doc(_uid).get()).data();
    if (data == null) return null;
    return _session(homeId, data['name'] as String);
  });

  @override
  Future<Session> createHome(String userName) => _guard(() async {
    final home = _db.collection('homes').doc();
    final batch = _db.batch()
      ..set(home, {'ownerId': _uid})
      ..set(_sub(home.id, 'members').doc(_uid), _member(userName))
      ..set(_user, {'homeId': home.id});
    await batch.commit();
    return _session(home.id, userName);
  });

  @override
  Future<Session> joinHome(String userName, String code) => _guard(() async {
    final key = code.trim().toUpperCase();
    final invite = RegExp(r'^[A-Z0-9]+$').hasMatch(key)
        ? (await _db.collection('invites').doc(key).get()).data()
        : null;
    if (invite == null) {
      throw const InviteException('Davet kodu bulunamadı.');
    }
    if (!DateTime.now().isBefore((invite['expiresAt'] as Timestamp).toDate())) {
      throw const InviteException('Davet kodunun süresi dolmuş.');
    }
    final homeId = invite['homeId'] as String;
    final batch = _db.batch()
      ..set(_sub(homeId, 'members').doc(_uid), _member(userName, code: key))
      ..set(_user, {'homeId': homeId});
    await batch.commit();
    return _session(homeId, userName);
  });

  @override
  Future<void> leaveHome(Session session) => _guard(() {
    final batch = _db.batch()
      ..delete(_sub(session.homeId, 'members').doc(session.member.id))
      ..delete(_user);
    return batch.commit();
  });

  @override
  Future<Invite> createInvite(String homeId) => _guard(() async {
    final code = List.generate(
      6,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    final expiresAt = DateTime.now().add(const Duration(hours: 24));
    await _db.collection('invites').doc(code).set({
      'homeId': homeId,
      'expiresAt': Timestamp.fromDate(expiresAt),
    });
    return Invite(code: code, expiresAt: expiresAt);
  });

  @override
  Stream<List<ShoppingItem>> watchItems(String homeId) => _sub(homeId, 'items')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => [for (final doc in s.docs) _item(doc)]);

  @override
  Stream<List<Member>> watchMembers(String homeId) => _sub(homeId, 'members')
      .orderBy('joinedAt')
      .snapshots()
      .map(
        (s) => [
          for (final doc in s.docs)
            Member(id: doc.id, name: doc.data()['name'] as String),
        ],
      );

  @override
  Stream<List<Receipt>> watchReceipts(String homeId) => _sub(homeId, 'receipts')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => [for (final doc in s.docs) _receipt(doc.data())]);

  // Yazmalar beklenmez: internet yokken de ekran hemen güncellensin.
  @override
  Future<void> addItem(
    String homeId, {
    required String name,
    required Member addedBy,
    double quantity = 1,
    Unit unit = Unit.adet,
    String market = '',
    Aisle category = Aisle.diger,
    int? unitPriceKurus,
  }) async {
    unawaited(
      _sub(homeId, 'items').add({
        'name': name,
        'quantity': quantity,
        'unit': unit.name,
        'addedBy': _person(addedBy),
        'market': market,
        'category': category.name,
        if (unitPriceKurus != null) 'unitPrice': unitPriceKurus / 100,
        'isChecked': false,
        'createdAt': Timestamp.now(),
      }),
    );
    unawaited(
      _sub(homeId, 'products').doc(_productId(name)).set({
        'name': name,
        'count': FieldValue.increment(1),
        'quantity': quantity,
        'unit': unit.name,
        'market': market,
        'category': category.name,
        'lastAddedAt': Timestamp.now(),
      }, SetOptions(merge: true)),
    );
  }

  // '/' belge kimliğinde kullanılamaz.
  String _productId(String name) =>
      'p_${Uri.encodeComponent(productKey(name))}';

  @override
  Stream<List<ProductStat>> watchProducts(String homeId) =>
      _sub(homeId, 'products').snapshots().map(
        (s) => [for (final doc in s.docs) _stat(doc.data())],
      );

  @override
  Future<void> rememberAisle(String homeId, String name, Aisle category) async {
    unawaited(
      _sub(homeId, 'products').doc(_productId(name)).set({
        'name': name,
        'category': category.name,
      }, SetOptions(merge: true)),
    );
  }

  @override
  Stream<List<ListTemplate>> watchTemplates(String homeId) =>
      _sub(homeId, 'templates')
          .orderBy('createdAt')
          .snapshots()
          .map((s) => [for (final doc in s.docs) _template(doc)]);

  @override
  Future<void> saveTemplate(
    String homeId,
    String name,
    List<TemplateItem> items,
  ) async {
    unawaited(
      _sub(homeId, 'templates').add({
        'name': name,
        'items': [for (final item in items) _templateJson(item)],
        'createdAt': Timestamp.now(),
      }),
    );
  }

  @override
  Future<void> deleteTemplate(String homeId, String templateId) async {
    unawaited(_sub(homeId, 'templates').doc(templateId).delete());
  }

  @override
  Future<void> setChecked(String homeId, String itemId, bool isChecked) async {
    unawaited(
      _sub(homeId, 'items').doc(itemId).update(_checked(isChecked)),
    );
  }

  @override
  Future<void> setMarket(String homeId, String itemId, String market) async {
    unawaited(_sub(homeId, 'items').doc(itemId).update({'market': market}));
  }

  @override
  Future<void> setCategory(String homeId, String itemId, Aisle category) async {
    unawaited(
      _sub(homeId, 'items').doc(itemId).update({'category': category.name}),
    );
  }

  @override
  Future<void> setAmount(
    String homeId,
    String itemId, {
    required double quantity,
    required Unit unit,
    int? unitPriceKurus,
  }) async {
    unawaited(
      _sub(homeId, 'items').doc(itemId).update({
        'quantity': quantity,
        'unit': unit.name,
        // Kayıtta TL (double), uygulamada kuruş.
        'unitPrice': unitPriceKurus == null ? null : unitPriceKurus / 100,
      }),
    );
  }

  @override
  Future<void> deleteItem(String homeId, String itemId) async {
    unawaited(_sub(homeId, 'items').doc(itemId).delete());
  }

  @override
  Future<void> saveReceipt(String homeId, Receipt receipt) async {
    final snapshot = await _sub(homeId, 'items').get();
    final items = [for (final doc in snapshot.docs) _item(doc)];
    final batch = _db.batch()
      ..set(_sub(homeId, 'receipts').doc(), {
        'market': receipt.market,
        'date': Timestamp.fromDate(receipt.date),
        'paidBy': _person(receipt.paidBy),
        'totalKurus': receipt.totalKurus,
        'discountKurus': receipt.discountKurus,
        'createdAt': Timestamp.now(),
        'entries': [
          for (final e in receipt.entries)
            {
              'name': e.name,
              'rawName': e.rawName,
              'totalKurus': e.totalKurus,
              'quantity': e.quantity,
              'isWeighed': e.isWeighed,
              'isMatched': e.isMatched,
              if (e.category != null) 'category': e.category!.name,
            },
        ],
      });
    for (final id in boughtItemIds(items, receipt)) {
      batch.update(_sub(homeId, 'items').doc(id), _checked(true));
    }
    unawaited(batch.commit());
    // Ayrı yazılır: silinmiş bir liste ürünü fiş kaydını düşürmesin.
    for (final MapEntry(:key, :value) in receiptAisles(items, receipt).entries) {
      await setCategory(homeId, key, value);
    }
  }

  _Json _checked(bool isChecked) => {
    'isChecked': isChecked,
    'checkedAt': isChecked ? Timestamp.now() : null,
  };

  Session _session(String homeId, String name) => Session(
    homeId: homeId,
    member: Member(id: _uid, name: name),
  );

  _Json _member(String name, {String? code}) => {
    'name': name,
    'joinedAt': Timestamp.now(),
    if (code != null) 'code': code,
  };

  _Json _person(Member member) => {'id': member.id, 'name': member.name};

  Member _readPerson(_Json data) =>
      Member(id: data['id'] as String, name: data['name'] as String);

  ShoppingItem _item(QueryDocumentSnapshot<_Json> doc) {
    final data = doc.data();
    final amount = storedAmount(data['quantity'], data['unit']);
    final price = data['unitPrice'] as num?;
    return ShoppingItem(
      id: doc.id,
      name: data['name'] as String,
      quantity: amount.quantity,
      unit: amount.unit,
      unitPriceKurus: price == null ? null : (price * 100).round(),
      oldQuantity: amount.oldText,
      addedBy: _readPerson(data['addedBy'] as _Json),
      isChecked: data['isChecked'] as bool? ?? false,
      checkedAt: (data['checkedAt'] as Timestamp?)?.toDate(),
      market: data['market'] as String,
      category: Aisle.fromCode(data['category']),
    );
  }

  ProductStat _stat(_Json data) => ProductStat(
    item: _templateItem(data),
    count: (data['count'] as num?)?.toInt() ?? 0,
    lastAddedAt: (data['lastAddedAt'] as Timestamp?)?.toDate(),
  );

  ListTemplate _template(QueryDocumentSnapshot<_Json> doc) {
    final data = doc.data();
    return ListTemplate(
      id: doc.id,
      name: data['name'] as String,
      items: [
        for (final item in data['items'] as List) _templateItem(item as Map),
      ],
    );
  }

  TemplateItem _templateItem(Map<dynamic, dynamic> data) {
    final price = data['unitPrice'] as num?;
    return TemplateItem(
      name: data['name'] as String,
      quantity: (data['quantity'] as num?)?.toDouble() ?? 1.0,
      unit: Unit.fromCode(data['unit']) ?? Unit.adet,
      unitPriceKurus: price == null ? null : (price * 100).round(),
      market: data['market'] as String? ?? '',
      category: Aisle.fromCode(data['category']),
    );
  }

  _Json _templateJson(TemplateItem item) {
    final price = item.unitPriceKurus;
    final category = item.category;
    return {
      'name': item.name,
      'quantity': item.quantity,
      'unit': item.unit.name,
      'market': item.market,
      if (price != null) 'unitPrice': price / 100,
      if (category != null) 'category': category.name,
    };
  }

  Receipt _receipt(_Json data) => Receipt(
    market: data['market'] as String,
    date: (data['date'] as Timestamp).toDate(),
    paidBy: _readPerson(data['paidBy'] as _Json),
    totalKurus: data['totalKurus'] as int,
    discountKurus: data['discountKurus'] as int,
    entries: [
      for (final e in data['entries'] as List)
        ReceiptEntry(
          name: e['name'] as String,
          rawName: e['rawName'] as String,
          totalKurus: e['totalKurus'] as int,
          quantity: (e['quantity'] as num).toDouble(),
          isWeighed: e['isWeighed'] as bool,
          isMatched: e['isMatched'] as bool,
          category: Aisle.fromCode(e['category']),
        ),
    ],
  );
}
