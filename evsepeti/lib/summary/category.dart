import '../format/text.dart';

// Sıra önemli: "PAT.CİPS" atıştırmalık, "SÜT Y.YAĞLI" süt sayılmalı.
final _categories = {
  'Temizlik': RegExp(
    r'DETERJAN|BULASIK|YUMUSATICI|CAMASIR|TUVALET K|HAVLU|'
    r'PECETE|COP (TORBA|POSET)|SUNGER|DOMESTOS',
  ),
  'Kişisel bakım': RegExp(
    r'SAMPUAN|SABUN|DIS (MACUN|FIRCA)|DEODORANT|\bPED\b|'
    r'BEBEK BEZ|TRAS',
  ),
  'Atıştırmalık': RegExp(
    r'CIPS|CIKOLATA|BISKUVI|GOFRET|KRAKER|FISTIK|FINDIK|'
    r'CEREZ|DONDURMA|\bKEK\b',
  ),
  'İçecek': RegExp(
    r'\bSU\b|\bSUYU\b|KOLA|PEPSI|FANTA|GAZOZ|SODA|\bCAY\b|KAHVE',
  ),
  'Et, tavuk, balık': RegExp(
    r'\bET\b|KIYMA|TAVUK|PILIC|BALIK|SUCUK|SALAM|'
    r'SOSIS|KOFTE|KUSBASI',
  ),
  'Sos ve salça': RegExp(r'SALCA|KETCAP|MAYONEZ'),
  'Süt ve kahvaltılık': RegExp(
    r'\bSUT\b|AYRAN|YOGURT|PEYNIR|KASAR|TEREYAG|'
    r'KAYMAK|YUMURTA|ZEYTIN\b|\bBAL\b|RECEL',
  ),
  'Ekmek ve unlu': RegExp(r'EKMEK|SIMIT|POGACA|YUFKA|LAVAS'),
  'Meyve ve sebze': RegExp(
    r'DOMATES|BIBER|PATATES|SOGAN|SALATALIK|\bELMA\b|'
    r'\bMUZ\b|PORTAKAL|MANDALINA|LIMON|HAVUC|MARUL|PATLICAN|KABAK|UZUM|'
    r'CILEK|KARPUZ|KAVUN',
  ),
  'Temel gıda': RegExp(
    r'\bYAG|ZEYTINYAG|SEKER|\bUN\b|PIRINC|BULGUR|MAKARNA|'
    r'MERCIMEK|NOHUT|FASULYE|\bTUZ\b',
  ),
};

/// Kategori ürün adından tahmin edilir.
String categoryOf(String name) {
  final folded = foldTurkish(name);
  for (final category in _categories.entries) {
    if (category.value.hasMatch(folded)) return category.key;
  }
  return 'Diğer';
}
