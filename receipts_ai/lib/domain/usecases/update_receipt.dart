import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../core/errors.dart';
import '../../core/result.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../utils/image_utils.dart';

class UpdateReceiptParams {
  UpdateReceiptParams({
    required this.original,
    required this.store,
    required this.total,
    required this.category,
    required this.ts,
    this.rawDate,
    this.imageBytes,
  });

  final Receipt original;
  final String store;
  final double total;
  final ReceiptCategory category;
  final DateTime ts;
  final String? rawDate;
  final Uint8List? imageBytes;
}

class UpdateReceiptUseCase {
  UpdateReceiptUseCase({
    required ReceiptRepository receiptRepository,
    required StorageRepository storageRepository,
  })  : _receiptRepository = receiptRepository,
        _storageRepository = storageRepository;

  final ReceiptRepository _receiptRepository;
  final StorageRepository _storageRepository;
  final _uuid = const Uuid();

  Future<Result<Receipt>> call(UpdateReceiptParams params) async {
    try {
      final original = params.original;
      String imageUrl = original.imageUrl;
      String? uploadedUrl;

      if (params.imageBytes != null) {
        final compressed = await compressImage(params.imageBytes!);
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4()}.jpg';
        final uploadResult = await _storageRepository.uploadReceiptImage(
          userId: original.userId,
          fileName: fileName,
          bytes: compressed,
          contentType: 'image/jpeg',
        );

        switch (uploadResult) {
          case Success(value: final url):
            uploadedUrl = url;
            imageUrl = url;
          case Failure(error: final error):
            return Failure(error);
        }
      }

      final updatedReceipt = original.copyWith(
        store: params.store,
        total: params.total,
        category: params.category,
        ts: params.ts,
        rawDate: params.rawDate,
        imageUrl: imageUrl,
      );

      final updateResult = await _receiptRepository.updateReceipt(updatedReceipt);

      return await updateResult.fold(
        onSuccess: (_) async {
          if (uploadedUrl != null && uploadedUrl != original.imageUrl) {
            await _storageRepository.deleteReceiptImage(
              remotePath: original.imageUrl,
            );
          }
          return Success(updatedReceipt);
        },
        onFailure: (error) async {
          if (uploadedUrl != null && uploadedUrl != original.imageUrl) {
            await _storageRepository.deleteReceiptImage(remotePath: uploadedUrl);
          }
          return Failure(error);
        },
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'receipts/update-error',
          message: 'Não foi possível atualizar o recibo.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }
}
