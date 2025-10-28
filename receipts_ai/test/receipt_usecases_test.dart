import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:receipts_ai/core/result.dart';
import 'package:receipts_ai/data/models/models.dart';
import 'package:receipts_ai/data/repositories/repositories.dart';
import 'package:receipts_ai/domain/usecases/delete_receipt.dart';
import 'package:receipts_ai/domain/usecases/update_receipt.dart';

class _FakeReceiptRepository implements ReceiptRepository {
  Receipt? lastSaved;
  Receipt? lastUpdated;
  String? lastDeletedId;

  @override
  Future<Result<Receipt>> addReceipt(Receipt receipt) async => Success(receipt);

  @override
  Future<Result<void>> deleteReceipt(String receiptId) async {
    lastDeletedId = receiptId;
    return const Success<void>(null);
  }

  @override
  Future<Result<List<Receipt>>> fetchReceipts({required String userId, int limit = 20, Receipt? startAfter}) async =>
      Success(<Receipt>[]);

  @override
  Stream<List<Receipt>> watchReceipts({required String userId, int limit = 20}) => const Stream.empty();

  @override
  Future<Result<void>> updateReceipt(Receipt receipt) async {
    lastUpdated = receipt;
    return const Success<void>(null);
  }
}

class _FakeStorageRepository implements StorageRepository {
  String? lastUploadPath;
  Uint8List? lastUploadedBytes;
  String? lastDeletedPath;

  @override
  Future<Result<void>> deleteReceiptImage({required String remotePath}) async {
    lastDeletedPath = remotePath;
    return const Success<void>(null);
  }

  @override
  Future<Result<String>> uploadReceiptImage({required String userId, required String fileName, required Uint8List bytes, String contentType = 'image/jpeg'}) async {
    lastUploadPath = 'receipts/$userId/$fileName';
    lastUploadedBytes = bytes;
    return const Success('https://example.com/new.jpg');
  }
}

Uint8List _fakeJpegBytes() {
  final image = img.Image(width: 2, height: 2);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      image.setPixelRgba(x, y, 120, 200, 80, 255);
    }
  }
  return Uint8List.fromList(img.encodeJpg(image));
}

void main() {
  test('UpdateReceiptUseCase atualiza metadados e faz upload de nova imagem', () async {
    final receiptRepo = _FakeReceiptRepository();
    final storageRepo = _FakeStorageRepository();
    final usecase = UpdateReceiptUseCase(
      receiptRepository: receiptRepo,
      storageRepository: storageRepo,
    );

    final original = Receipt(
      id: 'abc',
      userId: 'user1',
      store: 'Loja X',
      total: 100,
      category: ReceiptCategory.alimentacao,
      ts: DateTime(2025, 1, 10, 12, 0),
      rawDate: '10/01/2025',
      imageUrl: 'https://example.com/old.jpg',
      createdAt: DateTime.now(),
    );

    final result = await usecase(
      UpdateReceiptParams(
        original: original,
        store: 'Mercado Atualizado',
        total: 123.45,
        category: ReceiptCategory.transporte,
        ts: DateTime(2025, 1, 11, 18, 30),
        rawDate: '11/01/2025 18:30',
        imageBytes: _fakeJpegBytes(),
      ),
    );

    result.fold(
      onSuccess: (updated) {
        expect(updated.store, 'Mercado Atualizado');
        expect(updated.total, 123.45);
        expect(updated.category, ReceiptCategory.transporte);
        expect(updated.imageUrl, 'https://example.com/new.jpg');
        expect(storageRepo.lastUploadPath, isNotNull);
        expect(storageRepo.lastDeletedPath, original.imageUrl);
        expect(receiptRepo.lastUpdated?.id, original.id);
      },
      onFailure: (_) => fail('Atualização não deveria falhar'),
    );
  });

  test('DeleteReceiptUseCase remove recibo e imagem correspondente', () async {
    final receiptRepo = _FakeReceiptRepository();
    final storageRepo = _FakeStorageRepository();
    final usecase = DeleteReceiptUseCase(
      receiptRepository: receiptRepo,
      storageRepository: storageRepo,
    );

    final result = await usecase(
      DeleteReceiptParams(
        receiptId: 'abc',
        imageUrl: 'https://example.com/old.jpg',
      ),
    );

    result.fold(
      onSuccess: (_) {
        expect(receiptRepo.lastDeletedId, 'abc');
        expect(storageRepo.lastDeletedPath, 'https://example.com/old.jpg');
      },
      onFailure: (_) => fail('Exclusão não deveria falhar'),
    );
  });
}
