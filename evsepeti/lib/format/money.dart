/// 520000 kuruş -> "5.200,00"
String formatAmount(int kurus) {
  final sign = kurus < 0 ? '-' : '';
  final value = kurus.abs();
  final lira = (value ~/ 100).toString().replaceAll(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    '.',
  );
  final rest = (value % 100).toString().padLeft(2, '0');
  return '$sign$lira,$rest';
}

/// 520000 kuruş -> "5.200,00 TL"
String formatKurus(int kurus) => '${formatAmount(kurus)} TL';

/// Kuruş yoksa kısa yazım: "240 TL"
String formatKurusShort(int kurus) {
  final text = formatAmount(kurus);
  final short = text.endsWith(',00')
      ? text.substring(0, text.length - 3)
      : text;
  return '$short TL';
}

/// "5.200,00", "42,5" veya "42.50" -> kuruş. Geçersiz ya da eksiyse null.
int? parseKurus(String text) {
  var value = text.replaceAll(RegExp(r'\s|TL|₺'), '');
  if (value.contains(',')) {
    value = value.replaceAll('.', '').replaceFirst(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(value)) {
    value = value.replaceAll('.', '');
  }
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(value);
  if (match == null) return null;
  return int.parse(match[1]!) * 100 +
      int.parse((match[2] ?? '').padRight(2, '0'));
}
