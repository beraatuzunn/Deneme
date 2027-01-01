import 'package:firebase_auth/firebase_auth.dart';

import 'auth_repository.dart';

/// E-posta/şifre hesabı. Oturumu Firebase telefonda saklar.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Açılışta kayıtlı oturum; yoksa null.
  Future<Account?> currentAccount() async {
    final user = await _auth.authStateChanges().first;
    return user == null ? null : _account(user);
  }

  @override
  Future<Account> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = result.user!;
      try {
        await user.updateDisplayName(name);
      } on FirebaseAuthException {
        // Hesap açıldı; ad yazılamasa da giriş sürsün.
      }
      return Account(name: name, email: user.email ?? email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  @override
  Future<Account> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _account(result.user!);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Account _account(User user) {
    final email = user.email ?? '';
    final name = (user.displayName ?? '').trim();
    return Account(
      name: name.isEmpty ? email.split('@').first : name,
      email: email,
    );
  }

  String _message(FirebaseAuthException e) => switch (e.code) {
    'email-already-in-use' => 'Bu e-posta kayıtlı. Giriş yap.',
    'invalid-email' => 'E-posta adresini kontrol et.',
    'weak-password' => 'Şifre çok zayıf. Daha uzun bir şifre seç.',
    'invalid-credential' ||
    'user-not-found' ||
    'wrong-password' => 'E-posta veya şifre yanlış.',
    'user-disabled' => 'Bu hesap kapatılmış.',
    'too-many-requests' => 'Çok fazla deneme. Biraz sonra tekrar dene.',
    'network-request-failed' => 'İnternet bağlantısını kontrol et.',
    'operation-not-allowed' => 'Firebase konsolunda E-posta/Şifre girişi kapalı.',
    _ => 'Giriş yapılamadı (${e.code}): ${e.message ?? ''}',
  };
}
