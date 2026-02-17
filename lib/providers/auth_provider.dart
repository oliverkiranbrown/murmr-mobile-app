import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:matrix/matrix.dart';
import 'dart:async';
import 'matrix_providers.dart';

/// All the possible login states
enum AuthState { unknown, unauthenticated, authenticated }

final authStateProvider = 
  AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

final userProfileProvider = FutureProvider<UserProfile>((ref) async {
  final userId = ref.watch(userIdProvider);

  if (userId == null) {
    throw StateError('User not authenticated');
  }

  final matrix = await ref.watch(matrixServiceProvider.future);

  print('called provider');
  // Get latest infomation from server
  final displayname = await matrix.client.getProfileField(userId, 'displayname');
  final avatarUrl = await matrix.client.getProfileField(userId, 'avatar_url');

  //final cached = await matrix.client.getUserProfile(userId);

  // convert mxc URI to https
  return UserProfile(
    avatarUrl: Map.fromEntries(avatarUrl.entries)['avatar_url'] as Uri?,
    displayname: Map.fromEntries(displayname.entries)['displayname'] as String?,    
  );
});

final userIdProvider = 
  NotifierProvider<UserIdNotifier, String?>(UserIdNotifier.new);

class UserIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String userId) {
    state = userId;
  }
  
  void clear() {
    state = null;
  }
}

class AuthController extends AsyncNotifier<AuthState> {

  @override
  Future<AuthState> build() async {
    final matrix = await ref.read(matrixServiceProvider.future);
    // neat if else

    if (matrix.client.isLogged()) {
      // Rehydrate identity on app restart
      ref
        .read(userIdProvider.notifier)
        .set(matrix.client.userID!);

      return AuthState.authenticated;
    }

    return AuthState.unauthenticated;
  }

  Future<void> signInWithOIDC({bool register = false}) async {
    state = const AsyncLoading();

    try {
      final matrix = await ref.read(matrixServiceProvider.future);

      /// Reset before starting OIDC login
      await matrix.disposeClient();
      await matrix.init();
      matrix.onSync;

      await matrix.loginWithOIDC(
        register: register
      );

      ref
        .read(userIdProvider.notifier)
        .set(matrix.client.userID!);

      state = const AsyncData(AuthState.authenticated);
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') {
        // user closed Safari → clean abort
        print("User cancelled OIDC login");

        // IMPORTANT: reset any auth state
        await resetAuthAttempt();

        return;
      }  
      rethrow;
      
    }
  }

  Future<void> signIn(
    String username,
    String password
  ) async {
    state = const AsyncLoading();

    try {
      final matrix = await ref.read(matrixServiceProvider.future);
      final loginResponse = 
        await matrix.login(username: username, password: password);

        // Persit userId in dedicated provider
        ref
          .read(userIdProvider.notifier)
          .set(loginResponse.userId);
      
      state = const AsyncData(AuthState.authenticated);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> signOut() async {
    final matrix = await ref.read(matrixServiceProvider.future);
    
    await matrix.client.clearCache();
    /// Forget user existed on this device
    ref.read(userIdProvider.notifier).clear();
    /// refresh provider on signout
    ref.invalidate(matrixServiceProvider);

    state = const AsyncData(AuthState.unauthenticated);
  }

  Future<void> resetAuthAttempt() async {
    final matrix = await ref.read(matrixServiceProvider.future);

    // force a logout
    if (matrix.client.isLogged()) {
      await matrix.client.logout();
    }

    // Kill any partial state
    await matrix.client.clearCache();

    // Reset your Riverpod state
    state = const AsyncData(AuthState.unauthenticated);
  }
  
}