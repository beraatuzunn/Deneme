import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../format/date.dart';
import '../format/money.dart';
import '../products/price_history.dart';
import '../state/providers.dart';
import '../summary/month_summary.dart';
import '../widgets/empty_state.dart';
import '../widgets/price_change.dart';
import 'price_detail_screen.dart';
import 'receipts_screen.dart';

class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key});

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  /// null: içinde bulunulan ay.
  DateTime? _month;

  @override
  Widget build(BuildContext context) {
    final receipts = switch (ref.watch(receiptsProvider)) {
      AsyncData(:final value) => value,
      _ => const <Receipt>[],
    };
    final members = switch (ref.watch(membersProvider)) {
      AsyncData(:final value) => value,
      _ => const <Member>[],
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Özet')),
      body: receipts.isEmpty
          ? const EmptyState(
              icon: Icons.pie_chart_outline,
              title: 'Özet hazır değil',
              message: 'Harcaman ve fiyat değişimleri burada görünecek.',
            )
          : _content(receipts, members),
    );
  }

  Widget _content(List<Receipt> receipts, List<Member> members) {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    final month = _month ?? current;
    final oldest = receipts
        .map((receipt) => receipt.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final summary = buildMonthSummary(
      receipts: receipts,
      members: members,
      month: month,
    );
    final textTheme = Theme.of(context).textTheme;

    void show(int offset) =>
        setState(() => _month = DateTime(month.year, month.month + offset));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Önceki ay',
              onPressed: month.isAfter(DateTime(oldest.year, oldest.month))
                  ? () => show(-1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                formatMonth(month),
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: 'Sonraki ay',
              onPressed: month.isBefore(current) ? () => show(1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (summary.receipts.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Text('Bu ayda fiş yok.', textAlign: TextAlign.center),
          )
        else
          ..._details(
            summary,
            month == current
                ? now.day
                : DateTime(month.year, month.month + 1, 0).day,
          ),
      ],
    );
  }

  List<Widget> _details(MonthSummary summary, int days) {
    final textTheme = Theme.of(context).textTheme;
    final total = summary.totalKurus;
    final change = total - summary.previousTotalKurus;
    final entries = summary.products.fold(0, (sum, p) => sum + p.kurus);

    return [
      Text(
        formatKurus(total),
        style: textTheme.headlineMedium,
        textAlign: TextAlign.center,
      ),
      Text(
        summary.previousTotalKurus == 0
            ? 'Geçen ay fiş yok.'
            : 'Geçen ayın tamamı ${formatKurus(summary.previousTotalKurus)} · '
                  'fark ${_signed(change)}',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 16),
      _section('Kısa bakış', [
        _row('Fiş sayısı', '${summary.receipts.length}'),
        _row(
          'Fiş başı ortalama',
          formatKurus(total ~/ summary.receipts.length),
        ),
        _row('Günlük ortalama', formatKurus(total ~/ days)),
        if (summary.discountKurus > 0)
          _row('Sepet indirimi', formatKurus(summary.discountKurus)),
      ]),
      _section('Fiyatı artan ürünler', [
        if (summary.increases.isEmpty)
          const ListTile(title: Text('Bu ay artan fiyat görülmedi.')),
        for (final product in summary.increases) _change(summary, product),
      ]),
      if (summary.decreases.isNotEmpty)
        _section('Fiyatı düşen ürünler', [
          for (final product in summary.decreases) _change(summary, product),
        ]),
      _section('Nereye ne kadar', [
        for (final group in summary.categories.entries)
          _share(
            'category-${group.key}',
            group.key,
            group.value.fold(0, (sum, p) => sum + p.kurus),
            entries,
            [
              for (final p in group.value)
                _row('${p.name} · ${_amount(p)}', formatKurus(p.kurus)),
            ],
          ),
        if (total != entries)
          _row('İndirim ve fiş farkı', _signed(total - entries)),
      ]),
      _section('Markete göre', [
        for (final group in summary.markets.entries)
          _share(
            'market-${group.key}',
            '${group.key} (${group.value.length} fiş)',
            group.value.fold(0, (sum, r) => sum + r.totalKurus),
            total,
            [
              for (final receipt in group.value)
                ListTile(
                  title: Text(formatDate(receipt.date)),
                  trailing: Text(formatKurus(receipt.totalKurus)),
                  onTap: () => _open(ReceiptDetailScreen(receipt: receipt)),
                ),
            ],
          ),
      ]),
      _section('En çok harcadığın ürünler', [
        for (final p in summary.products.take(10))
          _row('${p.name} · ${_amount(p)}', formatKurus(p.kurus)),
      ]),
      // Paylaşım bölümleri tek kişide gösterilmez.
      if (summary.paid.length > 1) ...[
        _section('Kim ne ödedi', [
          for (final entry in summary.paid)
            _row(entry.member.name, formatKurus(entry.kurus)),
        ]),
        _section('Kim kime verecek', [
          if (summary.transfers.isEmpty)
            const ListTile(title: Text('Verilecek para yok.')),
          for (final transfer in summary.transfers)
            _row(
              '${transfer.from.name} → ${transfer.to.name}',
              formatKurus(transfer.kurus),
            ),
        ]),
      ],
    ];
  }

  String _signed(int kurus) =>
      '${kurus < 0 ? '-' : '+'}${formatKurus(kurus.abs())}';

  String _amount(ProductSpend p) {
    final quantity = p.quantity
        .toStringAsFixed(3)
        .replaceAll(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    return '$quantity ${p.isWeighed ? 'kg' : 'adet'}';
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  Widget _row(String title, String value) =>
      ListTile(dense: true, title: Text(title), trailing: Text(value));

  Widget _change(MonthSummary summary, ProductPrices product) {
    String point(PricePoint p) =>
        '${formatKurusShort(p.unitPriceKurus)}'
        '${p.isWeighed ? '/kg' : ''} (${p.market}, ${formatDate(p.date)})';
    final effect = summary.effectKurus(product);
    return ListTile(
      title: Text(product.name),
      subtitle: Text(
        'Önce ${point(product.previous!)}\n'
        'Şimdi ${point(product.latest)}\n'
        'Bu ayki alımına etkisi ${_signed(effect)}',
      ),
      trailing: PriceChange(product: product),
      onTap: () => _open(PriceDetailScreen(id: product.key)),
    );
  }

  Widget _share(
    String id,
    String title,
    int kurus,
    int of,
    List<Widget> children,
  ) {
    final ratio = of <= 0 ? 0.0 : (kurus / of).clamp(0.0, 1.0).toDouble();
    return ExpansionTile(
      key: PageStorageKey<String>(id),
      shape: const Border(),
      title: Row(
        children: [
          Expanded(child: Text(title)),
          Text(formatKurus(kurus)),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('%${(ratio * 100).round()}'),
          LinearProgressIndicator(value: ratio),
        ],
      ),
      children: children,
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}
