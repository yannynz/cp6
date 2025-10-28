import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors.dart';
import '../data/models/models.dart';
import '../data/repositories/repositories.dart';
import 'firebase_providers.dart';

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges();
});

final authControllerProvider =
    AutoDisposeAsyncNotifierProvider<AuthController, void>(AuthController.new);

class AuthController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    final result = await _repository.signIn(email: email, password: password);
    state = result.fold(
      onSuccess: (_) => const AsyncData(null),
      onFailure: _mapFailure,
    );
  }

  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final result = await _repository.signUp(email: email, password: password);
    state = result.fold(
      onSuccess: (_) => const AsyncData(null),
      onFailure: _mapFailure,
    );
  }

  Future<void> sendResetPassword({required String email}) async {
    state = const AsyncLoading();
    final result = await _repository.sendPasswordReset(email: email);
    state = result.fold(
      onSuccess: (_) => const AsyncData(null),
      onFailure: _mapFailure,
    );
  }

  Future<void> signOut() => _repository.signOut();

  AsyncValue<void> _mapFailure(AppException error) {
    return AsyncError<void>(error, error.stackTrace ?? StackTrace.current);
  }
}
