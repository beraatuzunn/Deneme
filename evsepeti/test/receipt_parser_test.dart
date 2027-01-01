import 'package:evsepeti/receipt/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('market, tarih, ürünler ve toplam okunur', () {
    final receipt = parseReceipt([
      'MİGROS TİCARET A.Ş.',
      'TARİH: 31.12.2026   SAAT: 14:32',
      'FİŞ NO: 0042',
      'TAM YGL SÜT 1L %1 *42,50',
      'KAŞAR PEYNİRİ 500G %1 *259,90',
      'TOPKDV *2,99',
      'TOPLAM *302,40',
      'KREDİ KARTI *302,40',
    ]);

    expect(receipt.market, 'Migros');
    expect(receipt.date, DateTime(2026, 12, 31));
    expect(receipt.items.map((item) => item.name), [
      'TAM YGL SÜT 1L',
      'KAŞAR PEYNİRİ 500G',
    ]);
    expect(receipt.items.map((item) => item.totalKurus), [4250, 25990]);
    expect(receipt.totalKurus, 30240);
    expect(receipt.needsTotalWarning, isFalse);
  });

  test('adet ve kilo satırı sonraki ürüne uygulanır', () {
    final receipt = parseReceipt([
      '2 AD X 15,00',
      'EKMEK %1 *30,00',
      '0,500 KG x 80,00',
      'DOMATES %1 *40,00',
      'TOPLAM *70,00',
    ]);

    expect(receipt.items[0].quantity, 2);
    expect(receipt.items[0].unitPriceKurus, 1500);
    expect(receipt.items[1].isWeighed, isTrue);
    expect(receipt.items[1].unitPriceKurus, 8000);
  });

  test('ürün ve sepet indirimleri düşülür', () {
    final receipt = parseReceipt([
      'YOĞURT 1KG *90,00',
      'İNDİRİM *-10,00',
      'ÇAY 1KG *1.234,50',
      'KART İNDİRİMİ -14,50',
      'TOPLAM İNDİRİM *24,50',
      'TOPLAM *1.300,00',
    ]);

    expect(receipt.items.map((item) => item.totalKurus), [8000, 123450]);
    expect(receipt.discountKurus, 1450);
    expect(receipt.needsTotalWarning, isFalse);
  });

  test('toplam tutmazsa veya okunamazsa uyarılır', () {
    final wrong = parseReceipt(['SÜT *42,50', 'TOPLAM *50,00']);

    expect(wrong.differenceKurus, 750);
    expect(wrong.needsTotalWarning, isTrue);
    expect(parseReceipt(['SÜT *42,50']).needsTotalWarning, isTrue);
  });

  test('adı okunamayan satır boş adla tutulur', () {
    final receipt = parseReceipt(['*12,00', 'TOPLAM *12,00']);

    expect(receipt.items.single.name, '');
    expect(receipt.items.single.totalKurus, 1200);
    expect(receipt.needsTotalWarning, isFalse);
  });

  // Gerçek fiş (BİM, 31.12.2026); adlar telefondaki okuma hatalarıyla.
  const bim = [
    'E-Arsiv Fatura',
    'BIM BIRLESIK MAGAZALAR A.S.',
    '31.12.2026 13:17 Sira No : 78',
    '2 ad X 1.00',
    'ALIŞVERIS POSETİ BIY 920 *2.00',
    'AVRAN 1.5 L DOST 1. " *64.50',
    'SÚT 1L DOST 1. " *52.50',
    'SÜT Y.YAGLI 1L DOST ., *48.50',
    'ACI KETÇAP 1 KG %1. *84.00',
    'SOS.CİPS FISTIK 200G %1. *45.00',
    'PAT.CİPS 110G/125G %1. *59.00',
    'PAT.CİPS 125 G LAYS %1. *59.00',
    'EKMEK TEKLİ %1. *20.00',
    'TEPSİ %20 *139.00',
    'TOPLAM KDV *27.78',
  ];
  const footer = [
    'Qr *573.50',
    'KDV MATRAH KDV TUTAR KDV DAHIL',
    '%1. 428.22 *4.28 *432.50',
    '%20 117.50 *23.50 *141.00',
  ];

  test('BİM e-arşiv: toplam okunur, KDV tablosu ürün olmaz', () {
    for (final totalRows in [
      ['Ödenecek KDV Dahil Tutar *573.50'],
      ['Odenecek KDV Dahil Tutar', '*573.50'],
      ['*573.50', 'Ödenecek KDV Dahil Tutar'],
      <String>[],
    ]) {
      final receipt = parseReceipt([...bim, ...totalRows, ...footer]);
      expect(receipt.market, 'BİM');
      expect(receipt.items.length, 10);
      expect(receipt.totalKurus, 57350);
      expect(receipt.needsTotalWarning, isFalse);
      expect(receipt.items.first.quantity, 2);
      expect(receipt.items.take(4).map((item) => item.name), [
        'ALIŞVERIS POSETİ BIY',
        'AVRAN 1.5 L DOST',
        'SÜT 1L DOST',
        'SÜT Y.YAGLI 1L DOST',
      ]);
    }
  });

  test('A101 ve eski yazarkasa toplam biçimleri', () {
    final a101 = parseReceipt([
      'YENİ MAĞAZACILIK A.Ş.',
      'AYRAN 1L %1 *30,00',
      'TOPKDV *0,30',
      'Vergiler Dahil Toplam Tutar *30,00',
    ]);
    expect(a101.market, 'A101');
    expect(a101.totalKurus, 3000);

    final old = parseReceipt([
      'BAŞAK MARKET',
      'SAKIZ %8 * 3,00',
      'KDV *0,22',
      'TOP *3,00',
      'NAKİT *5,00',
    ]);
    expect(old.items.length, 1);
    expect(old.totalKurus, 300);
  });

  test('toplam yazıları hiç okunmasa da KDV tablosu ürün olmaz', () {
    final receipt = parseReceipt([
      'AYRAN *64.60',
      'SÜT *62.50',
      'KETÇAP *307.50',
      'TEPSİ H20 *139.00',
      '*573.50',
      '*432.50',
      '*141.00',
    ]);

    expect(receipt.items.map((item) => item.name), [
      'AYRAN',
      'SÜT',
      'KETÇAP',
      'TEPSİ',
    ]);
    expect(receipt.totalKurus, 57350);
  });
}
