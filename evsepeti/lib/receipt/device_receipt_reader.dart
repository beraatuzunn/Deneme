import 'package:image_picker/image_picker.dart';

import '../ocr/ocr_service.dart';
import 'receipt_reader.dart';

class DeviceReceiptReader implements ReceiptReader {
  DeviceReceiptReader(this.ocr);

  final OcrService ocr;

  @override
  Future<String?> pickImage({required bool fromCamera}) async {
    final file = await ImagePicker().pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    );
    return file?.path;
  }

  @override
  Future<List<String>> readRows(String imagePath) async {
    // Web'de yol bir blob adresidir; XFile ikisini de okur.
    final result = await ocr.recognize(await XFile(imagePath).readAsBytes());
    return result.rows;
  }
}
