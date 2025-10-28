import 'package:receipts_ai/core/result.dart';
import 'package:receipts_ai/data/models/auth_user.dart';

abstract class AuthRepository {
  Stream<AuthUser?> authStateChanges();

  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  });

  Future<Result<AuthUser>> signUp({
    required String email,
    required String password,
  });

  Future<Result<void>> sendPasswordReset({required String email});

  Future<void> signOut();

  AuthUser? get currentUser;

  Future<String?> getIdToken();
}
