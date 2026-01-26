import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../../matrix/matrix_providers.dart';

/// All the possible login states
enum AuthState { unknown, unauthenticated, authenticated }

final authStateProvider = AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends AsyncNotifier<AuthState> {

  @override
  Future<AuthState> build() async {
    // TODO: implement build
    final matrix = await ref.read(matrixServiceProvider.future);
    
    if (matrix.client.isLogged()) {
      return AuthState.authenticated;
    }

    return AuthState.unauthenticated;
  }

  Future<void> signIn(
    String username,
    String password
  ) async {
    state = const AsyncLoading();

    try {
      final matrix = await ref.read(matrixServiceProvider.future);
      await matrix.login(username: username, password: password);
      
      state = const AsyncData(AuthState.authenticated);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> signOut() async {
    final matrix = await ref.read(matrixServiceProvider.future);
    await matrix.client.logout();
    await matrix.client.clearCache();

    state = const AsyncData(AuthState.unauthenticated);
  }
  
}