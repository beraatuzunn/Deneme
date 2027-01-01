import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../products/product_memory.dart';
import '../receipt/parsed_receipt.dart';
import '../receipt/receipt_parser.dart';
import '../state/providers.dart';
import 'receipt_review_screen.dart';

enum _Source { camera, gallery, manual }

/// Kaynak sorar; fotoğrafı okur ya da boş fişi elle doldurmak için açar.
Future<void> addReceipt(BuildContext context, WidgetRef ref) async {
  final source = await showModalBottomSheet<_Source>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (value, icon, label) in const [
            (_Source.camera, Icons.photo_camera_outlined, 'Kamera'),
            (_Source.gallery, Icons.photo_library_outlined, 'Galeri'),
            (_Source.manual, Icons.edit_outlined, 'Elle gir'),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.pop(context, value),
            ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return;

  final reader = ref.read(receiptReaderProvider);
  final repository = ref.read(homeRepositoryProvider);
  final homeId = ref.read(sessionProvider)!.homeId;
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  void showMessage(String text, {int seconds = 4}) => messenger.showSnackBar(
    SnackBar(
      duration: Duration(seconds: seconds),
      content: Text(text, maxLines: 6, overflow: TextOverflow.ellipsis),
    ),
  );

  Future<ProductMemory> loadMemory() async => ProductMemory(
    receipts: await repository.watchReceipts(homeId).first,
    items: await repository.watchItems(homeId).first,
  );

  if (source == _Source.manual) {
    final memory = await loadMemory();
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ReceiptReviewScreen(
          receipt: const ParsedReceipt(),
          memory: memory,
          isManual: true,
        ),
      ),
    );
    return;
  }

  var loading = false;
  List<String> rows;
  ProductMemory memory;
  try {
    final path = await reader.pickImage(fromCamera: source == _Source.camera);
    if (path == null || !context.mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      // Geri tuşu kapatırsa aşağıdaki pop yanlış sayfayı kapatır.
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    loading = true;
    rows = await reader.readRows(path);
    memory = await loadMemory();
    navigator.pop();
  } catch (error) {
    if (loading) navigator.pop();
    // Hata metni de yazılır: telefonda başka türlü görülemiyor.
    showMessage('Fiş okunamadı: $error', seconds: 20);
    return;
  }

  if (rows.isEmpty) {
    showMessage('Fişte yazı bulunamadı.');
    return;
  }
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => ReceiptReviewScreen(
        receipt: parseReceipt(rows),
        ocrRows: rows,
        memory: memory,
      ),
    ),
  );
}
