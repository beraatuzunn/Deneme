import '../products/unit.dart';
import 'text.dart';

/// 2.0 -> "2", 1.5 -> "1,5"
String formatQuantity(double value) => value
    .toStringAsFixed(3)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceAll('.', ',');

/// "2" ya da "1,5" -> sayı; geçersiz, sıfır ya da eksiyse null.
double? parseQuantity(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value != null && value.isFinite && value > 0 ? value : null;
}

// Anahtarlar `foldTurkish` biçimindedir.
const _unitWords = {
  '': Unit.adet,
  'ADET': Unit.adet,
  'TANE': Unit.adet,
  'PAKET': Unit.paket,
  'PKT': Unit.paket,
  'KG': Unit.kg,
  'KILO': Unit.kg,
  'G': Unit.g,
  'GR': Unit.g,
  'GRAM': Unit.g,
  'LT': Unit.lt,
  'L': Unit.lt,
  'LITRE': Unit.lt,
  'ML': Unit.ml,
};

final _amount = RegExp(r'^([0-9]+(?:[.,][0-9]+)?)\s*([A-Z]*)\.?$');

/// "2", "1,5 kg", "500 gr", "yarım kilo" -> miktar ve birim.
/// Boş yazı 1 adet; anlaşılmayan yazı null.
({double quantity, Unit unit})? parseAmount(String text) {
  final value = foldTurkish(
    text,
  ).trim().replaceFirst(RegExp(r'^YARIM\b'), '0,5');
  if (value.isEmpty) return (quantity: 1.0, unit: Unit.adet);
  final match = _amount.firstMatch(value);
  if (match == null) return null;
  final quantity = parseQuantity(match[1]!);
  final unit = _unitWords[match[2]];
  if (quantity == null || unit == null) return null;
  return (quantity: quantity, unit: unit);
}

/// Kayıtlı miktar. Yeni kayıtta sayı ve birim vardır; eskisinde serbest
/// metin (çevrilemezse `oldText` olarak aynen gösterilir).
({double quantity, Unit unit, String? oldText}) storedAmount(
  Object? quantity,
  Object? unit,
) {
  if (quantity is num) {
    return (
      quantity: quantity.toDouble(),
      unit: Unit.fromCode(unit) ?? Unit.adet,
      oldText: null,
    );
  }
  final text = quantity is String ? quantity : '';
  final parsed = parseAmount(text);
  return (
    quantity: parsed?.quantity ?? 1.0,
    unit: parsed?.unit ?? Unit.adet,
    oldText: parsed == null ? text : null,
  );
}
