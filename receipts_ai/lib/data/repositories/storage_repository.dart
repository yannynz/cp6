import 'dart:typed_data';

import 'package:receipts_ai/core/result.dart';

abstract class StorageRepository {
  Future<Result<String>> uploadReceiptImage({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    String contentType,
  });

  Future<Result<void>> deleteReceiptImage({required String remotePath});
}
