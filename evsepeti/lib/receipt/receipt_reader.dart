/// Fotoğraf seçme ve okuma. Testlerde sahtesi takılır.
abstract interface class ReceiptReader {
  /// Kullanıcı vazgeçerse null döner.
  Future<String?> pickImage({required bool fromCamera});

  /// Fişin satırları, yukarıdan aşağıya.
  Future<List<String>> readRows(String imagePath);
}
