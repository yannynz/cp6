import 'package:receipts_ai/core/result.dart';
import 'package:receipts_ai/data/models/receipt.dart';

abstract class ReceiptRepository {
  Future<Result<Receipt>> addReceipt(Receipt receipt);

  Future<Result<void>> updateReceipt(Receipt receipt);

  Future<Result<void>> deleteReceipt(String receiptId);

  Stream<List<Receipt>> watchReceipts({
    required String userId,
    int limit,
  });

  Future<Result<List<Receipt>>> fetchReceipts({
    required String userId,
    int limit,
    Receipt? startAfter,
  });
}
