import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../../core/errors.dart';
import '../../core/result.dart';
import 'storage_repository.dart';

class FirebaseStorageRepository implements StorageRepository {
  FirebaseStorageRepository(this._storage);

  final FirebaseStorage _storage;

  @override
  Future<Result<String>> uploadReceiptImage({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
  }) async {
    try {
      final ref = _storage.ref('receipts/$userId/$fileName');
      final metadata = SettableMetadata(contentType: contentType);
      await ref.putData(bytes, metadata);
      final downloadUrl = await ref.getDownloadURL();
      return Success(downloadUrl);
    } on FirebaseException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: 'Erro ao enviar imagem: ${e.message ?? ''}'.trim(),
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'storage/unknown',
          message: 'Erro inesperado ao enviar a imagem.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Result<void>> deleteReceiptImage({required String remotePath}) async {
    try {
      await _storage.refFromURL(remotePath).delete();
      return const Success<void>(null);
    } on FirebaseException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: 'Erro ao remover imagem: ${e.message ?? ''}'.trim(),
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'storage/unknown',
          message: 'Erro inesperado ao remover a imagem.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }
}
