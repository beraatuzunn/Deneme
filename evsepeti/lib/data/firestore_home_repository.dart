import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../products/product_memory.dart';
import 'home_repository.dart';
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
    required String quantity,
    required Member addedBy,
    String market = '',
  }) async {
    unawaited(
      _sub(homeId, 'items').add({
        'name': name,
        'quantity': quantity,
        'addedBy': _person(addedBy),
        'market': market,
        'isChecked': false,
        'createdAt': Timestamp.now(),
      }),
    );
  }

  @override
  Future<void> setChecked(String homeId, String itemId, bool isChecked) async {
    unawaited(
      _sub(homeId, 'items').doc(itemId).update({'isChecked': isChecked}),
    );
  }

  @override
  Future<void> setMarket(String homeId, String itemId, String market) async {
    unawaited(_sub(homeId, 'items').doc(itemId).update({'market': market}));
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
            },
        ],
      });
    for (final id in boughtItemIds(items, receipt)) {
      batch.update(_sub(homeId, 'items').doc(id), {'isChecked': true});
    }
    unawaited(batch.commit());
  }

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
    return ShoppingItem(
      id: doc.id,
      name: data['name'] as String,
      quantity: data['quantity'] as String,
      addedBy: _readPerson(data['addedBy'] as _Json),
      isChecked: data['isChecked'] as bool,
      market: data['market'] as String,
    );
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
        ),
    ],
  );
}
