import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../core/errors.dart';
import '../../core/result.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../utils/image_utils.dart';

class SaveReceiptParams {
  SaveReceiptParams({
    required this.userId,
    required this.store,
    required this.total,
    required this.category,
    required this.ts,
    required this.imageBytes,
    this.rawDate,
  });

  final String userId;
  final String store;
  final double total;
  final ReceiptCategory category;
  final DateTime ts;
  final Uint8List imageBytes;
  final String? rawDate;
}

class SaveReceiptUseCase {
  SaveReceiptUseCase({
    required ReceiptRepository receiptRepository,
    required StorageRepository storageRepository,
  })  : _receiptRepository = receiptRepository,
        _storageRepository = storageRepository;

  final ReceiptRepository _receiptRepository;
  final StorageRepository _storageRepository;
  final _uuid = const Uuid();

  Future<Result<Receipt>> call(SaveReceiptParams params) async {
    try {
      final compressed = await compressImage(params.imageBytes);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4()}.jpg';

      final uploadResult = await _storageRepository.uploadReceiptImage(
        userId: params.userId,
        fileName: fileName,
        bytes: compressed,
        contentType: 'image/jpeg',
      );

      return await uploadResult.fold(
        onSuccess: (imageUrl) async {
          final receipt = Receipt(
            id: '',
            userId: params.userId,
            store: params.store,
            total: params.total,
            category: params.category,
            ts: params.ts,
            rawDate: params.rawDate,
            imageUrl: imageUrl,
            createdAt: DateTime.now(),
          );
          return _receiptRepository.addReceipt(receipt);
        },
        onFailure: (error) async => Failure(error),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'receipts/save-error',
          message: 'Não foi possível salvar o recibo.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }
}
