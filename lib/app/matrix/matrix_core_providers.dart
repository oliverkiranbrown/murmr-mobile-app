import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_service.dart';
import 'package:murmr_mobile_app/shared/providers/auth_provider.dart';

// The Matrix plumbing every other provider builds on: one [MatrixService],
// its [Client], the sync stream, and the per-user profile-update signal.

/// Provide a single instance of MatrixService
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});

/// The raw Matrix [Client] from the initialised [MatrixService].
final matrixClientProvider = Provider<Client>((ref) {
  final matrix = ref.watch(matrixServiceProvider).value!;
  return matrix.client;
});

/// Listen to the stream to catch any updates, reflect this in state.
/// Every time Matrix syncs, notify riverpod
final matrixSyncProvider = StreamProvider.autoDispose<SyncUpdate>((ref) async* {
  final authState = await ref.watch(authStateProvider.future);

  if (authState != AuthState.authenticated) {
    throw StateError('Trying to sync when unauthenticated');
  }

  final matrix = await ref.watch(matrixServiceProvider.future);
  yield* matrix.client.onSync.stream;
});

/// Emits [userId] whenever an `m.room.member` event for them lands during
/// sync — i.e. their profile may have changed. Backed by the Matrix SDK's own
/// profile-cache invalidation signal ([Client.onUserProfileUpdate]), so
/// avatar/profile providers can refetch only when relevant instead of on
/// every sync tick.
final userProfileUpdateProvider = StreamProvider.autoDispose
    .family<String, String>((ref, userId) async* {
      final matrix = await ref.watch(matrixServiceProvider.future);
      yield* matrix.client.onUserProfileUpdate.stream.where(
        (id) => id == userId,
      );
    });
