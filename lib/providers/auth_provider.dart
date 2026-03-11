import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
//import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:matrix/matrix.dart';
import 'dart:async';
import 'matrix_providers.dart';

/// All the possible login states
enum AuthState { unknown, unauthenticated, authenticated }

final authStateProvider = 
  AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

final userProfileProvider = FutureProvider<UserProfile>((ref) async {

  /// grab the latest copy of matrix state from stream
  ref.watch(matrixSyncProvider);
  
  final matrix = await ref.read(matrixServiceProvider.future);
  final userId = matrix.client.userID;

  if (userId == null) {
    throw StateError('User not authenticated');
  }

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

// final userIdProvider = 
//   AsyncNotifierProvider<UserIdNotifier, String?>(UserIdNotifier.new);

// class UserIdNotifier extends AsyncNotifier<String?> {
//   @override
//   FutureOr<String?> build() async {
//     ref.watch(matrixSyncProvider);
//     final matrix = await ref.read(matrixServiceProvider.future);
//     return matrix.client.userID;
//   }
// }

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

    if (matrix.client.isLogged()) {
      //Rehydrate identity on app restart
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
      // await matrix.client.dispose();
      // await matrix.init();
      // matrix.onSync;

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

  Future<void> signOut() async {
    final matrix = await ref.read(matrixServiceProvider.future);

    /// 0. Maybe try here?
    await matrix.client.clearCache();
    
    /// 1. Stop the sync first
    await matrix.client.abortSync();

    /// 2. Logout of server session
    await matrix.client.logout();
    
    /// 3. Clear the local db
    /// Removed for now because it performs a new sync
    ///m await matrix.client.clearCache();
    
    /// 4. Dispose client
    await matrix.client.dispose();    
    
    /// 5. refresh provider on signout to force a new client instance next time
    ref.invalidate(matrixServiceProvider);
    // Getting a CircularDependencyError: Circular dependency detected.
    //This happens when a provider somehow depends on itself.
    //ref.invalidate(matrixSyncProvider);
    
    /// 6. Forget user existed on this device
    ref.read(userIdProvider.notifier).clear();

    state = const AsyncData(AuthState.unauthenticated);
  }

  Future<void> resetAuthAttempt() async {
    final matrix = await ref.read(matrixServiceProvider.future);

    // force a logout
    if (matrix.client.isLogged()) {
      await matrix.client.logout();
    }

    // Kill any partial state - no client 
    // should stay alive between acount changes
    // await matrix.client.clearCache();

    // Reset your Riverpod state
    state = const AsyncData(AuthState.unauthenticated);
  }
  
}