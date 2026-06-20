import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/providers/auth_provider.dart';
import 'package:murmr_mobile_app/utils/avatar_upload.dart';
import 'package:murmr_mobile_app/utils/matrix_profile.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import '../matrix/matrix_service.dart';
import 'package:image_picker/image_picker.dart';

/// Provide a single instance of MatrixService
//final matrixServiceProvider = FutureProvider.autoDispose<MatrixService>((ref) async {
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});

// could use this all over the place instead.
final matrixClientProvider = Provider<Client>((ref) {
  final matrix = ref.watch(matrixServiceProvider).value!;
  return matrix.client;
});

// the init tools require an async so doubt this can be direct?
// final matrixServiceProvider = Provider<MatrixService>((ref) {
//   final service = MatrixService();
//   service.init();
// });

/// Listen to the stream to catch any updates, reflect this in state.
/// Every time Matrix syncs, notify riverpod
//final matrixSyncProvider = StreamProvider.autoDispose<SyncUpdate>((ref) async* {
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

/// Provides the current user's display name, rebuilding on every Matrix sync.
final userDisplayNameProvider =
    AsyncNotifierProvider.autoDispose<UserDisplayNameNotifier, String?>(
      UserDisplayNameNotifier.new,
    );

class UserDisplayNameNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    if (userId == null) return null;

    /// Following: https://spec.matrix.org/v1.17/client-server-api/#get_matrixclientv3profileuseridkeyname
    final displayname = await matrix.client.getProfileField(
      userId,
      'displayname',
    );

    return Map.fromEntries(displayname.entries)['displayname'] as String?;
  }

  /// Method to update display name (accessed in settings UI)
  Future<void> set(String? displayname) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    if (userId == null) {
      state = AsyncError(StateError('No user id'), StackTrace.current);
      return;
    }

    await matrix.client.setProfileField(userId, 'displayname', {
      'displayname': displayname,
    });

    state = AsyncData(displayname);
  }
}

/// Provides the current user's profile photo, served from the local file
/// cache when available (see [fetchUserAvatarContent]).
///
/// See also [profilePhotoProvider] for the equivalent provider for any user.
final userProfilePhotoProvider =
    AsyncNotifierProvider.autoDispose<UserProfilePhotoNotifier, FileResponse?>(
      UserProfilePhotoNotifier.new,
    );

class UserProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  @override
  FutureOr<FileResponse?> build() async {
    final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    if (userId == null) return null;

    // Only refetch when this user's profile actually changes, not on every
    // sync tick.
    ref.watch(userProfileUpdateProvider(userId));

    return fetchUserAvatarContent(matrix.client, userId);
  }

  /// Updates the current user's profile photo.
  ///
  /// Wraps [image] in a [MatrixFile] (for automatic MIME-type detection from
  /// the filename) then delegates to [Client.setAvatar], which handles the
  /// upload and profile update in a single SDK call. Updates local state
  /// immediately so the UI reflects the change without waiting for the next sync.
  ///
  /// Also marks the local profile cache as outdated and pre-warms the file
  /// cache with the bytes already in hand, so other screens/providers
  /// showing this user's avatar pick up the change immediately rather than
  /// waiting on the profile cache's 1-day TTL or a relevant sync event.
  ///
  /// For room avatars, use [uploadAvatarFile] from `utils/avatar_upload.dart`
  /// instead — it performs the same [MatrixFile]-based upload but returns the
  /// MXC URI so the caller can set `m.room.avatar` via
  /// [Client.setRoomStateWithKey].
  ///
  /// Throws [MatrixException] if the upload or profile update fails.
  Future<void> set(XFile image) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = matrix.client.userID;
    final matrixFile = await xFileToMatrixFile(image);
    await matrix.client.setAvatar(matrixFile);

    if (userId != null) {
      /// Amazing that SDK supports this functionality - so nice. 
      await matrix.client.database.markUserProfileAsOutdated(userId);
      final field = await matrix.client.getProfileField(userId, 'avatar_url');
      final newUrl = Map.fromEntries(field.entries)['avatar_url'] as String?;
      if (newUrl != null) {
        await matrix.client.database.storeFile(
          Uri.parse(newUrl),
          matrixFile.bytes,
          DateTime.now().millisecondsSinceEpoch,
        );
      }
    }

    state = AsyncData(
      FileResponse(contentType: image.mimeType, data: matrixFile.bytes),
    );
  }
}

/// Ability to search through user directory
///
/// Following Riverpod's example putting an arg in a provider
/// https://riverpod.dev/docs/concepts2/family
final directorySearchProvider = AsyncNotifierProvider.autoDispose
    .family<DirectorySearchNotifier, List<Profile>, String>(
      DirectorySearchNotifier.new,
    );

class DirectorySearchNotifier extends AsyncNotifier<List<Profile>> {
  // Initalise the query values to use
  DirectorySearchNotifier(this.query);
  final String query;

  @override
  Future<List<Profile>> build() async {
    if (query.isEmpty) return [];

    final matrix = await ref.watch(matrixServiceProvider.future);

    final result = await matrix.client.searchUserDirectory(query, limit: 20);

    return result.results;
  }
}

/// Provides the profile photo for any [userId], served from the local file
/// cache when available (see [fetchUserAvatarContent]).
final profilePhotoProvider = AsyncNotifierProvider.autoDispose
    .family<ProfilePhotoNotifier, FileResponse?, String?>(
      ProfilePhotoNotifier.new,
    );

class ProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  ProfilePhotoNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {
    final matrix = await ref.watch(matrixServiceProvider.future);

    final userId = this.userId;
    if (userId == null) return null;

    // Only refetch when this user's profile actually changes, not on every
    // sync tick.
    ref.watch(userProfileUpdateProvider(userId));

    return fetchUserAvatarContent(matrix.client, userId);
  }
}

/// Provides a 40×40 thumbnail of the profile photo for any [userId], served
/// from the local file cache when available (see [fetchUserAvatarThumbnail]).
final profileThumbnailProvider = AsyncNotifierProvider.autoDispose
    .family<ProfileThumbnailNotifier, FileResponse?, String?>(
      ProfileThumbnailNotifier.new,
    );

class ProfileThumbnailNotifier extends AsyncNotifier<FileResponse?> {
  ProfileThumbnailNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {
    final matrix = await ref.watch(matrixServiceProvider.future);

    final userId = this.userId;
    if (userId == null) return null;

    // Only refetch when this user's profile actually changes, not on every
    // sync tick.
    ref.watch(userProfileUpdateProvider(userId));

    return fetchUserAvatarThumbnail(matrix.client, userId, 40, 40);
  }
}

/// Provides a 50×50 thumbnail of the avatar for a Matrix room [roomId],
/// served from the local file cache when available (see
/// [fetchRoomAvatarThumbnail]). The avatar URL itself comes from the room's
/// already-synced local state ([Room.avatar]), so changes via
/// [Room.setAvatar] are reflected as soon as that state syncs.
///
/// Returns null while loading or if the room has no avatar.
///
/// See also [profileThumbnailProvider] for the equivalent per-user provider.
final roomAvatarProvider = AsyncNotifierProvider.autoDispose
    .family<RoomAvatarNotifier, FileResponse?, String>(RoomAvatarNotifier.new);

/// Notifier for [roomAvatarProvider].
class RoomAvatarNotifier extends AsyncNotifier<FileResponse?> {
  RoomAvatarNotifier(this.roomId);
  final String roomId;

  @override
  FutureOr<FileResponse?> build() async {
    // No cheap per-room "did the avatar change" signal exists, so this still
    // rebuilds on every sync tick — but Room.avatar is a free local read, so
    // that's no longer the expensive part.
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) return null;

    return fetchRoomAvatarThumbnail(room, 50, 50);
  }
}

/// Provides the full [Profile] for any [userId] from the local Matrix cache.
final profileProvider = AsyncNotifierProvider.autoDispose
    .family<ProfileNotifier, Profile, String>(ProfileNotifier.new);

class ProfileNotifier extends AsyncNotifier<Profile> {
  ProfileNotifier(this.userId);
  final String userId;

  @override
  FutureOr<Profile> build() async {
    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);

    //if (userId == null) return null;

    /// This API takes from cache so won't update immediately after a change
    final profile = await matrix.client.getProfileFromUserId(userId);

    return profile;
  }
}

/// Represents a pending friendship request (either incoming or outgoing).
///
/// [room] is the `coop.murmr.relationship` room backing the request.
/// [other] is the other participant (not the current user).
class PendingRequest {
  final Room room;
  final User other;

  PendingRequest(this.room, this.other);
}

/// Returns a helper that identifies a room as a `coop.murmr.relationship` room.
///
/// Uses the immutable `m.room.create` state event, which is included in
/// stripped state and is therefore readable even when the current user has
/// only been invited (not yet joined).
bool _isRelationshipRoom(Room room) {
  final type = room.getState('m.room.create')?.content['type'] as String?;
  return type == 'coop.murmr.relationship';
}

/// Provides outgoing friendship requests: relationship rooms where the current
/// user has joined and the other participant has been invited but not yet joined.
final outgoingRequestsProvider =
    AsyncNotifierProvider<OutgoingRequestsNotifier, List<PendingRequest>>(
      OutgoingRequestsNotifier.new,
    );

/// Notifier for [outgoingRequestsProvider].
///
/// Rebuilds whenever Matrix syncs, scanning all rooms for outgoing requests.
/// Provides [cancelRequest] to retract a sent request.
class OutgoingRequestsNotifier extends AsyncNotifier<List<PendingRequest>> {
  @override
  FutureOr<List<PendingRequest>> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final pending = <PendingRequest>[];
    for (final room in matrix.client.rooms) {
      // Only consider relationship rooms — avoids false positives from event
      // rooms where an invited (not-yet-joined) member could look like a
      // pending friend request.
      if (!_isRelationshipRoom(room)) continue;

      final members = room.getParticipants();
      if (members.length != 2) continue;

      // Current user must be joined (we sent this request).
      final myMembers = members.where((m) => m.id == matrix.client.userID);
      if (myMembers.isEmpty) continue;
      if (myMembers.first.membership != Membership.join) continue;

      final other = members.firstWhere((m) => m.id != matrix.client.userID);
      // Other user must still be in the invited state.
      if (other.membership == Membership.invite) {
        pending.add(PendingRequest(room, other));
      }
    }

    return pending;
  }

  /// Cancels [req] by kicking the other user, then leaving and forgetting
  /// the relationship room. The kick revokes the invite so the other user
  /// does not see a stale request.
  Future<void> cancelRequest(PendingRequest req) async {
    await req.room.kick(req.other.id);
    await req.room.leave();
    await req.room.forget();
    ref.invalidateSelf(asReload: true);
  }
}

/// Provides incoming friendship requests: relationship rooms where the current
/// user has been invited but has not yet joined.
final incomingRequestsProvider =
    AsyncNotifierProvider<IncomingRequestsNotifier, List<PendingRequest>>(
      IncomingRequestsNotifier.new,
    );

/// Notifier for [incomingRequestsProvider].
///
/// Rebuilds whenever Matrix syncs. Provides [acceptRequest] and
/// [declineRequest] to respond to a pending friendship request.
class IncomingRequestsNotifier extends AsyncNotifier<List<PendingRequest>> {
  @override
  FutureOr<List<PendingRequest>> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    // Include Membership.leave in the participant filter so we can detect
    // the case where the inviter cancelled after sending the invite (i.e.
    // they left the room). The default filter excludes leave, which means
    // a stale invite room could appear valid if B's local cache hasn't yet
    // synced A's leave event. By explicitly checking for this state we make
    // the scan correct regardless of cache freshness.
    const broadFilter = [
      Membership.join,
      Membership.invite,
      Membership.knock,
      Membership.leave,
    ];

    final incoming = <PendingRequest>[];
    for (final room in matrix.client.rooms) {
      // `m.room.create` is a stripped state event, so it is available even
      // when the current user has only been invited and not yet joined.
      if (!_isRelationshipRoom(room)) continue;

      final members = room.getParticipants(broadFilter);
      if (members.length != 2) continue;

      // Current user must be in the invited state.
      final myMembers = members.where((m) => m.id == matrix.client.userID);
      if (myMembers.isEmpty) continue;
      if (myMembers.first.membership != Membership.invite) continue;

      final other = members.firstWhere((m) => m.id != matrix.client.userID);

      // The inviter left after sending the request — they retracted it.
      // Schedule a decline of this stale invite so the dead room is removed
      // from the local cache and cannot shadow a future request from the same
      // user. Future.microtask defers the side-effect until after build()
      // returns, keeping this function pure.
      if (other.membership == Membership.leave) {
        final staleRoom = room;
        Future.microtask(() async {
          try {
            await staleRoom.leave();
          } catch (_) {
            // Already declined — safe to ignore.
          }
          try {
            await staleRoom.forget();
          } catch (_) {
            // Already forgotten — safe to ignore.
          }
          ref.invalidateSelf(asReload: true);
        });
        continue;
      }

      incoming.add(PendingRequest(room, other));
    }

    return incoming;
  }

  /// Accepts an incoming friendship request by joining the relationship room.
  ///
  /// Joining promotes the current user's membership from `invite` to `join`,
  /// which both users are now `join` — the canonical "friends" state per the
  /// murmr architecture. Invalidates this provider so the UI updates.
  Future<void> acceptRequest(PendingRequest req) async {
    await req.room.join();
    ref.invalidateSelf(asReload: true);
  }

  /// Declines an incoming friendship request by leaving and forgetting the room.
  ///
  /// Leaves the room on the server and removes it from the local cache.
  /// Invalidates this provider so the UI updates.
  Future<void> declineRequest(PendingRequest req) async {
    await req.room.leave();
    await req.room.forget();
    ref.invalidateSelf(asReload: true);
  }
}
