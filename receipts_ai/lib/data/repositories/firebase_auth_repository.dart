import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors.dart';
import '../../core/result.dart';
import '../models/auth_user.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._firebaseAuth);

  final FirebaseAuth _firebaseAuth;

  @override
  Stream<AuthUser?> authStateChanges() {
    return _firebaseAuth.authStateChanges().map(_toAuthUser);
  }

  @override
  AuthUser? get currentUser => _toAuthUser(_firebaseAuth.currentUser);

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return Success(_toAuthUser(credential.user)!);
    } on FirebaseAuthException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: e.message ?? 'Não foi possível entrar. Tente novamente.',
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'auth/unknown',
          message: 'Erro inesperado ao entrar.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Result<AuthUser>> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return Success(_toAuthUser(credential.user)!);
    } on FirebaseAuthException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: e.message ?? 'Não foi possível criar a conta.',
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'auth/unknown',
          message: 'Erro inesperado ao criar a conta.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
      return const Success<void>(null);
    } on FirebaseAuthException catch (e, stack) {
      return Failure(
        AppException(
          code: e.code,
          message: e.message ?? 'Não foi possível enviar o e-mail de reset.',
          cause: e,
          stackTrace: stack,
        ),
      );
    } catch (e, stack) {
      return Failure(
        AppException(
          code: 'auth/unknown',
          message: 'Erro inesperado ao enviar o e-mail de reset.',
          cause: e,
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }

  @override
  Future<String?> getIdToken() async {
    return _firebaseAuth.currentUser?.getIdToken();
  }

  AuthUser? _toAuthUser(User? user) {
    if (user == null) return null;
    return AuthUser(id: user.uid, email: user.email);
  }
}
