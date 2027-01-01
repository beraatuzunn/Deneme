// Vurgulu harfler Türkçede yoktur; okuma hatasıyla gelir (SÚT).
const _from = 'çÇğĞıİöÖşŞüÜúÚùÙóÓíÍáÁâÂ';
const _to = 'CCGGIIOOSSUUUUUUOOIIAAAA';

/// Büyük harfe çevirir, Türkçe harfleri sadeleştirir ("süt" -> "SUT").
String foldTurkish(String text) => text.split('').map((char) {
  final index = _from.indexOf(char);
  return index < 0 ? char.toUpperCase() : _to[index];
}).join();

/// Aynı ürünü farklı yazımlarda eşleştiren anahtar.
String productKey(String name) =>
    foldTurkish(name).trim().replaceAll(RegExp(r'\s+'), ' ');
