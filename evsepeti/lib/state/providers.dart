import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/home_repository.dart';
import '../data/in_memory_home_repository.dart';
import '../data/models.dart';
import '../products/price_history.dart';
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

final priceHistoryProvider = Provider<List<ProductPrices>>(
  (ref) => switch (ref.watch(receiptsProvider)) {
    AsyncData(:final value) => buildPriceHistory(value),
    _ => const [],
  },
);
