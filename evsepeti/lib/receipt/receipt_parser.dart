import '../format/text.dart';
import 'parsed_receipt.dart';

// Satır sonundaki tutar: *42,50  -10,00  1.234,56 TL  10,00-
final _amount = RegExp(
  r'(-(?=[*\d]))?(?:\*|(?<=\s)[x¥](?=\s*\d))?\s*(-(?=\d))?'
  r'(\d{1,3}(?:\.\d{3})+|\d+)\s*[.,]\s*(\d{2})(-)?\s*(?:TL|₺)?$',
  caseSensitive: false,
);
// "2 AD X 15,00" veya "0,535 KG X 189,90"
final _quantityLine = RegExp(
  r'^(\d+(?:[.,]\d{1,3})?)\s*(ADET|AD|OD|KG)?\s*[X×*]\s*\*?\s*'
  r'(?:\d{1,3}(?:\.\d{3})+|\d+)[.,]\d{2}\s*(?:TL)?(?:\s*/\s*(?:ADET|AD|KG))?$',
);
final _date = RegExp(r'\b(\d{2})\s*([./-])\s*(\d{2})\s*\2\s*(\d{4}|\d{2})\b');

// Aşağıdakiler Türkçe harfleri sadeleştirilmiş büyük harfli metne uygulanır.
final _ignored = RegExp(
  r'\bARA ?T[O0]PLAM\b|T[O0]PKDV|\bT[O0]PLAM ?KDV|\bKDV ?T[O0]PLAM|'
  r'\bT[O0]PLAM\s+INDIRIM|\bINDIRIM(LER)?\s+T[O0]PLAM|^SAAT\s*:?$',
);
final _basketDiscount = RegExp(r'\b(SEPET|KART|PUAN|GENEL|FIS)');
// "Ödenecek KDV Dahil Tutar" KDV içerse de fiş toplamıdır.
final _grandTotal = RegExp(
  r'[O0]DENECEK|\bGENEL T[O0]PLAM\b|\bDAHIL\b.*\b(TUTAR|T[O0]PLAM)\b|'
  r'\b(TUTAR|T[O0]PLAM)\b.*\bDAHIL\b',
);
// Eski yazarkasalar yalnız "TOP" yazar.
final _total = RegExp(r'\bT[O0]PLAM\b|^T[O0]P\s*:?$');
final _cash = RegExp(r'^(NAKIT|PARA USTU)\b');
final _card = RegExp(
  r'^(KREDI|BANKA|YEMEK KARTI|[QO0]R\b)|\b(KREDI|BANKA) KARTI\b|'
  r'\b(VISA|MASTERCARD)\b',
);

final _vatAtEnd = RegExp(r"\s*[%#]\s*[0-9O]{1,2}[\s*.,]*$");
// Ayrı kalan KDV sütunu ve okuma artığı: 1."  .,  920 (%20)  X8
final _junkWord = RegExp(
  r'^([^A-Z0-9]+|[^A-Z0-9]+[0-9O]{1,2}[^A-Z0-9]*|'
  r'[0-9]{1,2}[^A-Z0-9]+|9[0O]?(1|8|10|18|20)\.?|'
  r'[XOH/](01|08|10|18|20|1|8)\.?)$',
);
final _marksAtEnd = RegExp(r'[\s*:]+$');
final _letter = RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]');

final _markets = {
  RegExp(r'\bMIGR[O0]S\b'): 'Migros',
  RegExp(r'\bBIM\b'): 'BİM',
  RegExp(r'\bA-?101\b|\bYENI MAGAZACILIK\b'): 'A101',
  RegExp(r'\bSOK\b'): 'ŞOK',
  RegExp(r'\bCARREFOUR'): 'CarrefourSA',
  RegExp(r'\bFILE\b'): 'File',
  RegExp(r'\bTARIM KREDI\b'): 'Tarım Kredi',
  RegExp(r'\bHAKMAR\b'): 'Hakmar',
  RegExp(r'\bMACROCENTER\b'): 'Macrocenter',
  RegExp(r'\bMETRO\b'): 'Metro',
};

/// [lines] yukarıdan aşağıya fiş satırlarıdır; ad ve tutar aynı satırdadır.
ParsedReceipt parseReceipt(List<String> lines) {
  final rows = [
    for (final line in lines)
      if (line.trim().isNotEmpty) line.trim(),
  ];
  final items = <ReceiptItem>[];
  DateTime? date;
  int? total;
  var basketDiscount = 0;
  var quantity = 1.0;
  var weighed = false;
  // Ürün bölümü bitti: sonrası toplam, ödeme ve KDV tablosudur.
  var ended = false;
  // Toplam yazısı okundu, tutarı ayrı satıra düştü.
  var pendingTotal = false;
  int? cardPaid;

  int sum() =>
      items.fold(0, (sum, item) => sum + item.totalKurus) - basketDiscount;

  for (final row in rows) {
    final rowDate = _readDate(row);
    if (rowDate != null) {
      date ??= rowDate;
      continue;
    }
    // Toplamdan sonrası ödeme ve alt bilgidir.
    if (total != null) continue;

    final count = _quantityLine.firstMatch(foldTurkish(row));
    if (count != null) {
      final value = double.parse(count[1]!.replaceAll(',', '.'));
      if (value > 0) {
        quantity = value;
        weighed = count[2] == 'KG';
      }
      continue;
    }

    final amount = _amount.firstMatch(row);
    final prefix = amount == null ? row : row.substring(0, amount.start);
    final label = foldTurkish(prefix).trim();
    final isGrandTotal =
        !label.contains('MATRAH') && _grandTotal.hasMatch(label);
    final isSummary =
        !isGrandTotal &&
        (_ignored.hasMatch(label) ||
            label.contains('KDV') ||
            label.contains('MATRAH'));
    final isTotal = isGrandTotal || (!isSummary && _total.hasMatch(label));

    if (amount == null) {
      // Başlıktaki sütun adları ürün bölümünü bitirmesin.
      if (items.isEmpty) continue;
      // Ödemeden sonraki "tutar" yazıları KDV tablosunundur.
      if (isTotal && cardPaid == null) pendingTotal = true;
      if (isTotal ||
          isSummary && label.contains('PLAM') && !label.contains('ARA')) {
        ended = true;
      }
      continue;
    }

    final kurus =
        int.parse(amount[3]!.replaceAll('.', '')) * 100 + int.parse(amount[4]!);
    final negative =
        amount[1] != null || amount[2] != null || amount[5] != null;

    if (isSummary) {
      // "Ara toplam"dan sonra indirim satırları gelebilir.
      if (items.isNotEmpty && !label.contains('ARA')) ended = true;
      continue;
    }
    if (negative || label.contains('INDIRIM')) {
      if (items.isEmpty || _basketDiscount.hasMatch(label)) {
        basketDiscount += kurus;
      } else {
        items.last = items.last.discounted(kurus);
      }
      continue;
    }
    if (isTotal) {
      total = kurus;
      continue;
    }
    if (_cash.hasMatch(label) || _card.hasMatch(label)) {
      // Nakitte verilen para toplamdan büyük olabilir.
      if (_card.hasMatch(label) || kurus == sum()) cardPaid ??= kurus;
      if (items.isNotEmpty) ended = true;
      continue;
    }

    var name = prefix
        .replaceAll(_vatAtEnd, '')
        .replaceAll(_marksAtEnd, '')
        .trim();
    final words = name.split(RegExp(r'\s+'));
    while (words.length > 1 && _junkWord.hasMatch(foldTurkish(words.last))) {
      words.removeLast();
    }
    name = words.join(' ').replaceAll('Ú', 'Ü').replaceAll('Ó', 'Ö');
    final unnamed = _letter.allMatches(name).length < 2;

    // Yalnız tutar olan satır, toplamın kendisi olabilir.
    if (unnamed && (pendingTotal || (items.length > 1 && kurus == sum()))) {
      total = kurus;
      continue;
    }
    // Toplam yazısı hiç eşleşmediyse: okunan ürünlerin toplamına %5 yakın,
    // adsız bir tutar fiş toplamıdır; sonrası KDV tablosu ve ödemedir.
    if (unnamed) {
      final named = items.where((item) => item.name.isNotEmpty);
      final namedSum = named.fold(0, (sum, item) => sum + item.totalKurus);
      if (named.length >= 3 && (kurus - namedSum).abs() * 20 <= namedSum) {
        total = kurus;
        continue;
      }
    }
    if (ended) continue;

    items.add(
      ReceiptItem(
        // Okunamayan ad boş kalır; onay ekranında sorulur.
        name: unnamed ? '' : name,
        grossKurus: kurus,
        quantity: quantity,
        isWeighed: weighed,
      ),
    );
    quantity = 1.0;
    weighed = false;
  }

  total ??= cardPaid;
  // Toplam, yazısından önce tek başına okunduysa ürün sayılmasın.
  if (items.length > 1 &&
      items.last.name.isEmpty &&
      items.last.grossKurus == total) {
    items.removeLast();
  }

  return ParsedReceipt(
    market: _readMarket(rows),
    date: date,
    totalKurus: total,
    items: items,
    discountKurus: basketDiscount,
  );
}

DateTime? _readDate(String row) {
  final match = _date.firstMatch(row);
  if (match == null) return null;
  final day = int.parse(match[1]!);
  final month = int.parse(match[3]!);
  var year = int.parse(match[4]!);
  if (year < 100) year += 2000;
  final date = DateTime(year, month, day);
  return date.day == day && date.month == month ? date : null;
}

String? _readMarket(List<String> rows) {
  for (final row in rows.take(10)) {
    final folded = foldTurkish(row);
    for (final market in _markets.entries) {
      if (market.key.hasMatch(folded)) return market.value;
    }
  }
  // Bilinen zincir değilse ilk başlık satırı.
  for (final row in rows.take(3)) {
    if (!_amount.hasMatch(row) &&
        !RegExp('ARSIV|FATURA|BILGI FISI').hasMatch(foldTurkish(row)) &&
        _letter.allMatches(row).length >= 3) {
      return row;
    }
  }
  return null;
}
