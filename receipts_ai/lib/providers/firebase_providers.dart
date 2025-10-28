import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/firebase_auth_repository.dart';
import '../data/repositories/firebase_receipt_repository.dart';
import '../data/repositories/firebase_storage_repository.dart';
import '../data/repositories/receipt_repository.dart';
import '../data/repositories/storage_repository.dart';
import '../data/services/ai_service.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseStorageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

final aiServiceProvider = Provider<AiService>((ref) {
  return AiService();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final auth = ref.watch(firebaseAuthProvider);
  return FirebaseAuthRepository(auth);
});

final receiptRepositoryProvider = Provider<ReceiptRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  return FirebaseReceiptRepository(firestore);
});

final storageRepositoryProvider = Provider<StorageRepository>((ref) {
  final storage = ref.watch(firebaseStorageProvider);
  return FirebaseStorageRepository(storage);
});
