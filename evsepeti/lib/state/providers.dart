import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/home_repository.dart';
import '../data/in_memory_home_repository.dart';
import '../data/list_template.dart';
import '../data/models.dart';
import '../products/aisle.dart';
import '../products/price_history.dart';
import '../products/product_memory.dart';
import '../receipt/ml_kit_receipt_reader.dart';
import '../receipt/receipt_reader.dart';
import 'auth.dart';

final receiptReaderProvider = Provider<ReceiptReader>(
  (ref) => MlKitReceiptReader(),
);

/// Uygulamada `main.dart` Firestore deposunu verir; testler bunu kullanır.
final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => InMemoryHomeRepository(),
);

/// Yeniden açılışta ve girişte hesabın evi geri gelir.
final restoreSessionProvider = FutureProvider<Session?>((ref) {
  if (ref.watch(accountProvider) == null) return null;
  return ref.watch(homeRepositoryProvider).restoreSession();
});

class SessionNotifier extends Notifier<Session?> {
  @override
  Session? build() => switch (ref.watch(restoreSessionProvider)) {
    AsyncData(:final value) => value,
    _ => null,
  };

  Future<void> createHome(String userName) async {
    state = await ref.read(homeRepositoryProvider).createHome(userName);
  }

  Future<void> joinHome(String userName, String code) async {
    state = await ref.read(homeRepositoryProvider).joinHome(userName, code);
  }

  Future<void> leaveHome() async {
    final session = state;
    if (session == null) return;
    await ref.read(homeRepositoryProvider).leaveHome(session);
    state = null;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session?>(
  SessionNotifier.new,
);

/// Alışveriş modu yalnız bu telefonda, uygulama açıkken tutulur.
class ShoppingModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final shoppingModeProvider = NotifierProvider<ShoppingModeNotifier, bool>(
  ShoppingModeNotifier.new,
);

/// Kapatılan (market, reyon) grupları; uygulama açıkken tutulur.
class CollapsedAislesNotifier extends Notifier<Set<(String, Aisle)>> {
  @override
  Set<(String, Aisle)> build() => const {};

  void toggle((String, Aisle) group) => state = state.contains(group)
      ? ({...state}..remove(group))
      : {...state, group};

  void expand((String, Aisle) group) {
    if (state.contains(group)) toggle(group);
  }
}

final collapsedAislesProvider =
    NotifierProvider<CollapsedAislesNotifier, Set<(String, Aisle)>>(
      CollapsedAislesNotifier.new,
    );

final itemsProvider = StreamProvider<List<ShoppingItem>>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(homeRepositoryProvider).watchItems(session.homeId);
});

final membersProvider = StreamProvider<List<Member>>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(homeRepositoryProvider).watchMembers(session.homeId);
});

final receiptsProvider = StreamProvider<List<Receipt>>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(homeRepositoryProvider).watchReceipts(session.homeId);
});

final productsProvider = StreamProvider<List<ProductStat>>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(homeRepositoryProvider).watchProducts(session.homeId);
});

final templatesProvider = StreamProvider<List<ListTemplate>>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(const []);
  return ref.watch(homeRepositoryProvider).watchTemplates(session.homeId);
});

final productMemoryProvider = Provider<ProductMemory>(
  (ref) => ProductMemory(
    receipts: switch (ref.watch(receiptsProvider)) {
      AsyncData(:final value) => value,
      _ => const [],
    },
    items: switch (ref.watch(itemsProvider)) {
      AsyncData(:final value) => value,
      _ => const [],
    },
    stats: switch (ref.watch(productsProvider)) {
      AsyncData(:final value) => value,
      _ => const [],
    },
  ),
);

final priceHistoryProvider = Provider<List<ProductPrices>>(
  (ref) => switch (ref.watch(receiptsProvider)) {
    AsyncData(:final value) => buildPriceHistory(value),
    _ => const [],
  },
);
