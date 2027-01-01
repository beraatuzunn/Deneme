import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_repository.dart';

/// Uygulamada `main.dart` Firebase deposunu verir; testler bunu kullanır.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => InMemoryAuthRepository(),
);

/// Açılışta oturumu açık hesap; testler de bunu kullanır.
final initialAccountProvider = Provider<Account?>((ref) => null);

class AccountNotifier extends Notifier<Account?> {
  @override
  Account? build() => ref.read(initialAccountProvider);

  Future<void> register(String name, String email, String password) async {
    state = await ref
        .read(authRepositoryProvider)
        .register(name: name, email: email, password: password);
  }

  Future<void> signIn(String email, String password) async {
    state = await ref
        .read(authRepositoryProvider)
        .signIn(email: email, password: password);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = null;
  }
}

final accountProvider = NotifierProvider<AccountNotifier, Account?>(
  AccountNotifier.new,
);
