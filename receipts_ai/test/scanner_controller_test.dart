import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:receipts_ai/core/errors.dart';
import 'package:receipts_ai/core/result.dart';
import 'package:receipts_ai/data/models/models.dart';
import 'package:receipts_ai/data/repositories/repositories.dart';
import 'package:receipts_ai/domain/usecases/usecases.dart';
import 'package:receipts_ai/presentation/scanner/scanner_state.dart';
import 'package:receipts_ai/providers/firebase_providers.dart';
import 'package:receipts_ai/providers/scanner_provider.dart';
import 'package:receipts_ai/providers/usecase_providers.dart';

Uint8List _fakeJpegBytes() {
  final image = img.Image(width: 2, height: 2);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      image.setPixelRgba(x, y, 150, 180, 210, 255);
    }
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 70));
}

class _StubStorageRepository implements StorageRepository {
  String? lastDeleted;

  @override
  Future<Result<void>> deleteReceiptImage({required String remotePath}) async {
    lastDeleted = remotePath;
    return const Success<void>(null);
  }

  @override
  Future<Result<String>> uploadReceiptImage({required String userId, required String fileName, required Uint8List bytes, String contentType = 'image/jpeg'}) async =>
      Success('https://example.com/$fileName');
}

class _StubReceiptRepository implements ReceiptRepository {
  Receipt? lastAdded;

  @override
  Future<Result<Receipt>> addReceipt(Receipt receipt) async {
    lastAdded = receipt;
    return Success(receipt.copyWith(id: 'generated-id'));
  }

  @override
  Future<Result<void>> deleteReceipt(String receiptId) async => const Success<void>(null);

  @override
  Future<Result<List<Receipt>>> fetchReceipts({required String userId, int limit = 20, Receipt? startAfter}) async =>
      Success(<Receipt>[]);

  @override
  Future<Result<void>> updateReceipt(Receipt receipt) async => const Success<void>(null);

  @override
  Stream<List<Receipt>> watchReceipts({required String userId, int limit = 20}) => const Stream.empty();
}

class _StubAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => const AuthUser(id: 'user-1', email: 'user@test.com');

  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  @override
  Future<String?> getIdToken() async => 'token';

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async => const Success<void>(null);

  @override
  Future<Result<AuthUser>> signIn({required String email, required String password}) async =>
      Success(AuthUser(id: 'user-1', email: email));

  @override
  Future<Result<AuthUser>> signUp({required String email, required String password}) async =>
      Success(AuthUser(id: 'user-1', email: email));

  @override
  Future<void> signOut() async {}
}

void main() {
  test('ScannerController salva recibo com sucesso', () async {
    final receiptRepo = _StubReceiptRepository();
    final storageRepo = _StubStorageRepository();

    final container = ProviderContainer(
      overrides: [
        extractReceiptUseCaseProvider.overrideWith((ref) {
          return ExtractReceiptUseCase((_) async {
            return Success(
              ReceiptExtraction(
                store: 'Supermercado',
                total: 87.9,
                category: ReceiptCategory.alimentacao,
                ts: DateTime(2025, 1, 2, 14, 30),
                rawDate: '02/01/2025 14:30',
              ),
            );
          });
        }),
        saveReceiptUseCaseProvider.overrideWith((ref) {
          return SaveReceiptUseCase(
            receiptRepository: receiptRepo,
            storageRepository: storageRepo,
          );
        }),
        authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
        scannerControllerProvider.overrideWith((ref) {
          final extract = ref.watch(extractReceiptUseCaseProvider);
          final save = ref.watch(saveReceiptUseCaseProvider);
          final auth = ref.watch(authRepositoryProvider);
          final controller = ScannerController(
            extractUseCase: extract,
            saveReceiptUseCase: save,
            authRepository: auth,
          );
          controller.state = controller.state.copyWith(
            status: ScannerStatus.editing,
            imageBytes: _fakeJpegBytes(),
            extraction: ReceiptExtraction(
              store: 'Supermercado',
              total: 87.9,
              category: ReceiptCategory.alimentacao,
              ts: DateTime(2025, 1, 2, 14, 30),
              rawDate: '02/01/2025 14:30',
            ),
          );
          return controller;
        }),
      ],
    );

    final controller = container.read(scannerControllerProvider.notifier);

    final result = await controller.saveReceipt(
      store: 'Supermercado',
      total: 87.9,
      category: ReceiptCategory.alimentacao,
      ts: DateTime(2025, 1, 2, 14, 30),
      rawDate: '02/01/2025 14:30',
    );

    expect(result.isSuccess, true);
    expect(receiptRepo.lastAdded?.store, 'Supermercado');
    expect(storageRepo.lastDeleted, isNull);
  });

  test('ScannerController retorna falha quando sem imagem', () async {
    final container = ProviderContainer(
      overrides: [
        extractReceiptUseCaseProvider.overrideWith((ref) {
          return ExtractReceiptUseCase((_) async {
            return Failure(
              AppException(message: 'erro', code: 'test'),
            );
          });
        }),
        saveReceiptUseCaseProvider.overrideWith((ref) {
          return SaveReceiptUseCase(
            receiptRepository: _StubReceiptRepository(),
            storageRepository: _StubStorageRepository(),
          );
        }),
        authRepositoryProvider.overrideWithValue(_StubAuthRepository()),
      ],
    );

    final controller = container.read(scannerControllerProvider.notifier);
    final result = await controller.saveReceipt(
      store: 'Loja',
      total: 10,
      category: ReceiptCategory.alimentacao,
      ts: DateTime.now(),
    );

    expect(result.isFailure, true);
  });
}
