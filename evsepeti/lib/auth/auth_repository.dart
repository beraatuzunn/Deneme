class Account {
  const Account({required this.name, required this.email});

  final String name;
  final String email;
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

abstract interface class AuthRepository {
  Future<Account> register({
    required String name,
    required String email,
    required String password,
  });

  Future<Account> signIn({required String email, required String password});

  Future<void> signOut();
}

/// Testler için: hesaplar bellekte tutulur.
class InMemoryAuthRepository implements AuthRepository {
  final _accounts = <String, (Account, String)>{};

  @override
  Future<Account> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = email.toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthException('Bu e-posta kayıtlı. Giriş yap.');
    }
    final account = Account(name: name, email: key);
    _accounts[key] = (account, password);
    return account;
  }

  @override
  Future<Account> signIn({
    required String email,
    required String password,
  }) async {
    final found = _accounts[email.toLowerCase()];
    if (found == null) {
      throw const AuthException('Bu e-postayla hesap yok. Önce kaydol.');
    }
    if (found.$2 != password) throw const AuthException('Şifre yanlış.');
    return found.$1;
  }

  @override
  Future<void> signOut() async {}
}
