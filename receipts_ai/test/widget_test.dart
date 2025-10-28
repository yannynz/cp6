// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:receipts_ai/core/result.dart';
import 'package:receipts_ai/data/models/models.dart';
import 'package:receipts_ai/data/repositories/repositories.dart';
import 'package:receipts_ai/presentation/auth/sign_in_page.dart';
import 'package:receipts_ai/providers/auth_providers.dart';
import 'package:receipts_ai/providers/firebase_providers.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(null);

  @override
  Future<String?> getIdToken() async => 'token';

  @override
  Future<Result<void>> sendPasswordReset({required String email}) async {
    return const Success<void>(null);
  }

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    return Success(AuthUser(id: 'uid', email: email));
  }

  @override
  Future<Result<AuthUser>> signUp({
    required String email,
    required String password,
  }) async {
    return Success(AuthUser(id: 'uid', email: email));
  }

  @override
  Future<void> signOut() async {}
}

class _FakeAuthController extends AuthController {
  @override
  Future<void> build() async {}
}

void main() {
  testWidgets('renders sign-in flow placeholder', (tester) async {
    final fakeRepo = _FakeAuthRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          authControllerProvider.overrideWith(() => _FakeAuthController()),
        ],
        child: const MaterialApp(
          home: SignInPage(),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('Receipts AI'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
