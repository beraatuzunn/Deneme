import 'package:evsepeti/data/models.dart';
import 'package:evsepeti/summary/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

const ayse = Member(id: '1', name: 'Ayşe');
const mert = Member(id: '2', name: 'Mert');
const can = Member(id: '3', name: 'Can');

Receipt receipt(Member payer, int kurus, {DateTime? date, String? product}) =>
    Receipt(
      market: 'Migros',
      date: date ?? DateTime(2026, 12, 10),
      paidBy: payer,
      totalKurus: kurus,
      entries: [
        if (product != null)
          ReceiptEntry(name: product, rawName: '', totalKurus: kurus),
      ],
    );

void main() {
  final december = DateTime(2026, 12);

  test('ay sonunda Mert, Ayşe için 1.000 TL borçlu', () {
    final summary = buildMonthSummary(
      receipts: [
        receipt(ayse, 520000),
        receipt(mert, 320000),
        receipt(mert, 99900, date: DateTime(2026, 11, 30)),
      ],
      members: [ayse, mert],
      month: december,
    );

    expect(summary.totalKurus, 840000);
    final transfer = summary.transfers.single;
    expect(transfer.from, mert);
    expect(transfer.to, ayse);
    expect(transfer.kurus, 100000);
  });

  test('bölünemeyen kuruş kaybolmaz', () {
    final summary = buildMonthSummary(
      receipts: [receipt(ayse, 100)],
      members: [ayse, mert, can],
      month: december,
    );

    expect(summary.transfers.map((t) => t.kurus), [33, 33]);
    expect(summary.transfers.map((t) => t.to), everyElement(ayse));
  });

  test('yalnız bu ay fiyatı artan ürünler listelenir', () {
    final summary = buildMonthSummary(
      receipts: [
        receipt(ayse, 4000, date: DateTime(2026, 11, 1), product: 'Süt'),
        receipt(ayse, 4500, product: 'Süt'),
        receipt(ayse, 3000, date: DateTime(2026, 10, 1), product: 'Ekmek'),
        receipt(ayse, 3500, date: DateTime(2026, 11, 1), product: 'Ekmek'),
      ],
      members: [ayse],
      month: december,
    );

    expect(summary.increases.map((p) => p.name), ['Süt']);
  });

  test('tek kişide kategori, market ve geçen ay hesaplanır', () {
    final summary = buildMonthSummary(
      receipts: [
        receipt(ayse, 4000, product: 'Süt', date: DateTime(2026, 11, 5)),
        receipt(ayse, 5000, product: 'Süt'),
        receipt(ayse, 5900, product: 'PAT.CİPS 125 G'),
      ],
      members: [ayse],
      month: december,
    );

    expect(summary.previousTotalKurus, 4000);
    expect(summary.categories.keys, ['Atıştırmalık', 'Süt ve kahvaltılık']);
    expect(summary.markets.keys, ['Migros']);
    expect(summary.effectKurus(summary.increases.single), 1000);
    expect(summary.paid.length, 1);
  });
}
