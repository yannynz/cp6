import '../../core/errors.dart';
import '../../core/result.dart';
import '../../data/repositories/repositories.dart';

class DeleteReceiptParams {
  DeleteReceiptParams({
    required this.receiptId,
    required this.imageUrl,
  });

  final String receiptId;
  final String imageUrl;
}

class DeleteReceiptUseCase {
  DeleteReceiptUseCase({
    required ReceiptRepository receiptRepository,
    required StorageRepository storageRepository,
  })  : _receiptRepository = receiptRepository,
        _storageRepository = storageRepository;

  final ReceiptRepository _receiptRepository;
  final StorageRepository _storageRepository;

  Future<Result<void>> call(DeleteReceiptParams params) async {
    try {
      final deleteResult = await _receiptRepository.deleteReceipt(params.receiptId);

      return await deleteResult.fold(
        onSuccess: (_) async {
          final storageResult = await _storageRepository.deleteReceiptImage(
            remotePath: params.imageUrl,
          );

          return storageResult.fold(
            onSuccess: (_) => const Success<void>(null),
            onFailure: (error) => Failure(error),
          );
        },
        onFailure: (error) => Failure(error),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'receipts/delete-error',
          message: 'Não foi possível remover o recibo.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }
}
