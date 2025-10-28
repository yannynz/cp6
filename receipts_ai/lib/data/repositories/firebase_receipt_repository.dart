import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/errors.dart';
import '../../core/result.dart';
import '../models/receipt.dart';
import 'receipt_repository.dart';

class FirebaseReceiptRepository implements ReceiptRepository {
  FirebaseReceiptRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('receipts');

  @override
  Future<Result<Receipt>> addReceipt(Receipt receipt) async {
    try {
      final docRef =
          receipt.id.isEmpty ? _collection.doc() : _collection.doc(receipt.id);
      final payload = {
        ...receipt.copyWith(id: docRef.id).toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      await docRef.set(payload);
      final stored = await docRef.get();
      final storedData = stored.data() ?? <String, dynamic>{};
      storedData['createdAt'] ??= Timestamp.now();
      final receiptStored = Receipt.fromMap(storedData, id: stored.id);
      return Success(receiptStored);
    } on FirebaseException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: 'Erro ao salvar recibo: ${e.message ?? 'tente novamente.'}',
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'receipts/unknown',
          message: 'Erro inesperado ao salvar o recibo.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Result<void>> updateReceipt(Receipt receipt) async {
    try {
      await _collection.doc(receipt.id).update(receipt.toMap());
      return const Success<void>(null);
    } on FirebaseException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: 'Erro ao atualizar recibo: ${e.message ?? ''}'.trim(),
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'receipts/unknown',
          message: 'Erro inesperado ao atualizar o recibo.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Result<void>> deleteReceipt(String receiptId) async {
    try {
      await _collection.doc(receiptId).delete();
      return const Success<void>(null);
    } on FirebaseException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: 'Erro ao deletar recibo: ${e.message ?? ''}'.trim(),
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'receipts/unknown',
          message: 'Erro inesperado ao deletar o recibo.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Stream<List<Receipt>> watchReceipts({
    required String userId,
    int limit = 20,
  }) {
    return _collection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Receipt.fromMap(doc.data(), id: doc.id))
            .toList());
  }

  @override
  Future<Result<List<Receipt>>> fetchReceipts({
    required String userId,
    int limit = 20,
    Receipt? startAfter,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _collection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        final snapshot = await _collection.doc(startAfter.id).get();
        if (snapshot.exists) {
          query = query.startAfterDocument(snapshot);
        }
      }

      final result = await query.get();
      final receipts = result.docs
          .map((doc) => Receipt.fromMap(doc.data(), id: doc.id))
          .toList();
      return Success(receipts);
    } on FirebaseException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: 'Erro ao buscar recibos: ${e.message ?? ''}'.trim(),
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'receipts/unknown',
          message: 'Erro inesperado ao buscar recibos.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }
}
