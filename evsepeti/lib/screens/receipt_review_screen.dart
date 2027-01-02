import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../format/date.dart';
import '../format/money.dart';
import '../format/text.dart';
import '../products/aisle.dart';
import '../products/product_memory.dart';
import '../receipt/parsed_receipt.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/aisle_picker.dart';
import '../widgets/product_picker.dart';

const _decimalKeyboard = TextInputType.numberWithOptions(decimal: true);

class ReceiptReviewScreen extends ConsumerStatefulWidget {
  const ReceiptReviewScreen({
    super.key,
    required this.receipt,
    required this.memory,
    this.listId,
    this.isManual = false,
    this.ocrRows = const [],
  });

  final ParsedReceipt receipt;
  final ProductMemory memory;

  /// Fişin eklendiği liste; null: günü gelmiş aktif listeler.
  final String? listId;

  /// Fotoğrafsız, elle doldurulan fiş.
  final bool isManual;

  /// Cihazın fotoğraftan okuduğu ham satırlar; hata bildirmek için.
  final List<String> ocrRows;

  @override
  ConsumerState<ReceiptReviewScreen> createState() =>
      _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends ConsumerState<ReceiptReviewScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _market;
  late final TextEditingController _discount;
  late final TextEditingController _total;
  late final List<_Row> _rows;
  // Silinen satırların denetleyicileri ekran kapanınca bırakılır.
  final _removed = <_Row>[];
  late DateTime _date;
  late bool _dateWasRead;
  String? _payerId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final receipt = widget.receipt;
    final discount = receipt.discountKurus;
    final total = receipt.totalKurus;
    _market = TextEditingController(text: receipt.market ?? '');
    _discount = TextEditingController(
      text: discount == 0 ? '' : formatAmount(discount),
    );
    _total = TextEditingController(
      text: total == null ? '' : formatAmount(total),
    );
    _rows = [
      for (final item in receipt.items)
        _Row.fromItem(item, widget.memory.productFor(item.name)),
      if (widget.isManual) _Row(),
    ];

    // Gelecekteki ya da çok eski tarih yanlış okumadır.
    final today = DateUtils.dateOnly(DateTime.now());
    final read = receipt.date;
    _dateWasRead =
        widget.isManual ||
        (read != null && !read.isAfter(today) && read.year >= 2020);
    _date = _dateWasRead && read != null ? read : today;
  }

  @override
  void dispose() {
    _market.dispose();
    _discount.dispose();
    _total.dispose();
    for (final row in [..._rows, ..._removed]) {
      row.dispose();
    }
    super.dispose();
  }

  int get _computedKurus {
    var sum = 0;
    for (final row in _rows) {
      sum += parseKurus(row.price.text) ?? 0;
    }
    return sum - (parseKurus(_discount.text) ?? 0);
  }

  String? get _warning {
    if (_total.text.trim().isEmpty) {
      return widget.isManual ? null : 'Fiş toplamı okunamadı, kontrol et.';
    }
    final total = parseKurus(_total.text);
    final computed = _computedKurus;
    if (total == null || total == computed) return null;
    return 'Toplam tutmuyor: satırlar ${formatKurus(computed)}, '
        'fiş ${formatKurus(total)}.';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _dateWasRead = true;
    });
  }

  Future<void> _chooseProduct(_Row row) async {
    final picked = await pickProduct(
      context,
      receiptName: row.rawName,
      products: widget.memory.products,
    );
    if (picked == null || !mounted) return;
    final key = productKey(row.rawName);
    setState(() {
      // Bu fişteki aynı adlı satırlara tekrar sorulmaz.
      for (final other in _rows) {
        final sameName =
            key.isNotEmpty &&
            !other.isAnswered &&
            productKey(other.rawName) == key;
        if (identical(other, row) || sameName) {
          other.name.text = picked;
          other.matched = true;
        }
      }
    });
  }

  /// Elle seçilmediyse addan önerilir; ad değişince öneri de değişir.
  Aisle _aisleOf(_Row row) =>
      row.aisle ?? widget.memory.aisleFor(row.name.text);

  Future<void> _chooseAisle(_Row row) async {
    final picked = await pickAisle(context);
    if (picked == null || !mounted) return;
    final key = productKey(row.name.text);
    setState(() {
      // Aynı adlı satırlar aynı reyonda olur.
      for (final other in _rows) {
        final sameName =
            key.isNotEmpty && productKey(other.name.text) == key;
        if (identical(other, row) || sameName) other.aisle = picked;
      }
    });
  }

  Future<void> _save(Session session, Member payer) async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    void showMessage(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));

    if (!_form.currentState!.validate()) {
      showMessage('Kırmızı alanları düzelt.');
      return;
    }
    if (_rows.isEmpty) {
      showMessage('En az bir ürün ekle.');
      return;
    }
    final total = parseKurus(_total.text) ?? _computedKurus;
    if (total <= 0) {
      showMessage('Toplam sıfırdan büyük olmalı.');
      return;
    }

    final receipt = Receipt(
      market: _market.text.trim(),
      date: _date,
      paidBy: payer,
      totalKurus: total,
      discountKurus: parseKurus(_discount.text) ?? 0,
      entries: [
        for (final row in _rows)
          ReceiptEntry(
            name: row.name.text.trim(),
            rawName: row.rawName,
            totalKurus: parseKurus(row.price.text)!,
            quantity: _parseQuantity(row.quantity.text)!,
            isWeighed: row.isWeighed,
            isMatched: row.isAnswered,
            category: _aisleOf(row),
          ),
      ],
    );

    setState(() => _saving = true);
    try {
      await ref
          .read(homeRepositoryProvider)
          .saveReceipt(session.homeId, receipt, listId: widget.listId);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      showMessage('Fiş kaydedilemedi.');
      return;
    }
    showMessage('Fiş kaydedildi.');
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final members = switch (ref.watch(membersProvider)) {
      AsyncData(:final value) => value,
      _ => [session.member],
    };
    final payer = members.firstWhere(
      (member) => member.id == (_payerId ?? session.member.id),
      orElse: () => session.member,
    );
    final warning = _warning;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isManual ? 'Fiş ekle' : 'Fiş onayı'),
        actions: [
          if (widget.ocrRows.isNotEmpty)
            TextButton(
              onPressed: _showOcrText,
              child: const Text('Okunan metin'),
            ),
        ],
      ),
      body: Form(
        key: _form,
        // Tembel liste kullanılmaz: ekran dışındaki alanlar da doğrulanmalı.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _market,
                decoration: const InputDecoration(labelText: 'Market'),
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? 'Marketi yaz.' : null,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Tarih',
                    helperText: _dateWasRead
                        ? null
                        : 'Fişten okunamadı, kontrol et.',
                    suffixIcon: const Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(formatDate(_date)),
                ),
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Kim ödedi'),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isDense: true,
                    isExpanded: true,
                    value: payer.id,
                    items: [
                      for (final member in members)
                        DropdownMenuItem(
                          value: member.id,
                          child: Text(member.name),
                        ),
                    ],
                    onChanged: (id) => setState(() => _payerId = id),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < _rows.length; i++) _itemCard(i),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _rows.add(_Row())),
                  icon: const Icon(Icons.add),
                  label: const Text('Satır ekle'),
                ),
              ),
              _amountField(
                key: const Key('discount'),
                controller: _discount,
                label: 'Sepet indirimi',
                optional: true,
              ),
              const SizedBox(height: 12),
              _amountField(
                key: const Key('total'),
                controller: _total,
                label: 'Fiş toplamı',
                helper: widget.isManual
                    ? 'Boş bırakırsan satırlar toplanır.'
                    : null,
                optional: true,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (warning != null) ...[
                Container(
                  key: const Key('totalWarning'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.tag,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(warning),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton(
                onPressed: _saving ? null : () => _save(session, payer),
                child: Text(widget.isManual ? 'Kaydet' : 'Onayla'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _itemCard(int index) {
    final row = _rows[index];
    return Card(
      key: ObjectKey(row),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: Key('name$index'),
                    controller: row.name,
                    decoration: InputDecoration(
                      labelText: row.nameMissing ? 'Adı okunamadı' : 'Ürün',
                      helperText: row.showsReceiptName
                          ? 'Fişte: ${row.rawName}'
                          : null,
                      suffixIcon: IconButton(
                        tooltip: 'Ürün seç',
                        onPressed: () => _chooseProduct(row),
                        icon: const Icon(Icons.list),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (text) =>
                        (text ?? '').trim().isEmpty ? 'Ürün adını yaz.' : null,
                  ),
                ),
                IconButton(
                  tooltip: 'Satırı sil',
                  onPressed: () =>
                      setState(() => _removed.add(_rows.removeAt(index))),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            if (row.asksProduct)
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  backgroundColor: AppColors.tag,
                  label: const Text('Bu hangi ürün?'),
                  onPressed: () => _chooseProduct(row),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: Key('quantity$index'),
                    controller: row.quantity,
                    keyboardType: _decimalKeyboard,
                    decoration: InputDecoration(
                      labelText: row.isWeighed ? 'Kilo' : 'Adet',
                    ),
                    validator: (text) =>
                        _parseQuantity(text) == null ? 'Geçersiz' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _amountField(
                    key: Key('price$index'),
                    controller: row.price,
                    label: 'Tutar',
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.category_outlined),
                    label: Text('Reyon: ${_aisleOf(row).label}'),
                    onPressed: () => _chooseAisle(row),
                  ),
                  // Fotoğraftan gelmeyen satırda birimi kullanıcı seçer.
                  if (row.rawName.isEmpty)
                    FilterChip(
                      label: const Text('Kilo ile'),
                      selected: row.isWeighed,
                      onSelected: (value) =>
                          setState(() => row.isWeighed = value),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showOcrText() {
    final text = widget.ocrRows.join('\n');
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Okunan metin'),
        content: SingleChildScrollView(child: SelectableText(text)),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: text)),
            child: const Text('Kopyala'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  Widget _amountField({
    required Key key,
    required TextEditingController controller,
    required String label,
    bool optional = false,
    String? helper,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: _decimalKeyboard,
      decoration: InputDecoration(
        labelText: label,
        suffixText: 'TL',
        helperText: helper,
      ),
      // Toplam uyarısı yazdıkça güncellensin.
      onChanged: (_) => setState(() {}),
      validator: (text) {
        final value = (text ?? '').trim();
        if (optional && value.isEmpty) return null;
        return parseKurus(value) == null ? 'Geçersiz tutar' : null;
      },
    );
  }
}

class _Row {
  _Row({
    String name = '',
    String price = '',
    double quantity = 1,
    this.rawName = '',
    this.isWeighed = false,
    this.nameMissing = false,
    this.matched = false,
  }) : name = TextEditingController(text: name),
       price = TextEditingController(text: price),
       quantity = TextEditingController(text: _formatQuantity(quantity));

  factory _Row.fromItem(ReceiptItem item, String? product) => _Row(
    name: product ?? item.name,
    matched: product != null,
    price: formatAmount(item.totalKurus),
    quantity: item.quantity,
    rawName: item.name,
    isWeighed: item.isWeighed,
    nameMissing: item.name.isEmpty,
  );

  final TextEditingController name;
  final TextEditingController price;
  final TextEditingController quantity;
  final String rawName;
  bool isWeighed;
  final bool nameMissing;
  bool matched;

  /// Elle seçilen reyon.
  Aisle? aisle;

  bool get showsReceiptName =>
      rawName.isNotEmpty && productKey(name.text) != productKey(rawName);
  bool get isAnswered =>
      matched || productKey(name.text) != productKey(rawName);
  bool get asksProduct => rawName.isNotEmpty && !isAnswered;

  void dispose() {
    name.dispose();
    price.dispose();
    quantity.dispose();
  }
}

String _formatQuantity(double value) => value == value.roundToDouble()
    ? '${value.toInt()}'
    : '$value'.replaceAll('.', ',');

double? _parseQuantity(String? text) {
  final value = double.tryParse((text ?? '').trim().replaceAll(',', '.'));
  return value != null && value.isFinite && value > 0 ? value : null;
}
