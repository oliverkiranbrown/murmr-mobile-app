import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/providers/auth_provider.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/mxc_to_http.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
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

/// Grab user display name
/// TODO: Apply DRY and simplify code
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

/// Method to grab user profile
///
/// Slightly redundant, have a general [profilePhotoProvider]
/// However, this accesses Synapse directly, without cache allowing
/// for immediate updates.
/// TODO: Refactor this to follow DRY
final userProfilePhotoProvider =
    AsyncNotifierProvider.autoDispose<UserProfilePhotoNotifier, FileResponse?>(
      UserProfilePhotoNotifier.new,
    );

class UserProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  @override
  FutureOr<FileResponse?> build() async {
    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    //matrix.client.inviteBy3PID(roomId, body)

    if (userId == null) return null;

    /// This API call hits server directly rather than cache, getting the latest change instantly
    /// Following: https://spec.matrix.org/v1.17/client-server-api/#get_matrixclientv3profileuseridkeyname
    final avatarUrl = await matrix.client.getProfileField(userId, 'avatar_url');

    /// Unpack Map<String, Object?> structure
    final uri = Map.fromEntries(avatarUrl.entries)['avatar_url'] as String?;

    if (uri == null) {
      return null;
    }

    /// grab media id from uri
    final [serverName, mediaId] = mxcToHttp(uri);

    /// Get the FileResponse from the API to view the result
    final fileResponse = await matrix.client.getContent(serverName, mediaId);

    return fileResponse;
  }

  /// Method to update the profile photo (accessed in settings UI)
  Future<void> set(XFile image) async {
    final bytes = await image.readAsBytes();

    final matrixFile = MatrixFile(bytes: bytes, name: image.name);

    final matrix = await ref.read(matrixServiceProvider.future);

    await matrix.client.setAvatar(matrixFile);

    /// test for phones

    state = AsyncData(FileResponse(contentType: image.mimeType, data: bytes));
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

/// TODO: Refactor this to follow DRY
final profilePhotoProvider = AsyncNotifierProvider.autoDispose
    .family<ProfilePhotoNotifier, FileResponse?, String?>(
      ProfilePhotoNotifier.new,
    );

class ProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  ProfilePhotoNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {
    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);

    if (userId == null) return null;

    /// This API takes from cache so won't update immediately after a change
    final profile = await matrix.client.getUserProfile(userId!);
    final avatarUrl = profile.avatarUrl;

    if (avatarUrl == null) return null;

    /// grab media id from uri
    final [serverName, mediaId] = mxcToHttp(avatarUrl.toString());

    /// Get the FileResponse from the API to view the result
    final fileResponse = await matrix.client.getContent(serverName, mediaId);

    return fileResponse;
  }
}

/// TODO: Refactor this to follow DRY
final profileThumbnailProvider = AsyncNotifierProvider.autoDispose
    .family<ProfileThumbnaillNotifier, FileResponse?, String?>(
      ProfileThumbnaillNotifier.new,
    );

class ProfileThumbnaillNotifier extends AsyncNotifier<FileResponse?> {
  ProfileThumbnaillNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {
    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);

    if (userId == null) return null;

    final avatarUrl = await matrix.client.getProfileField(
      userId!,
      'avatar_url',
    );

    /// Unpack Map<String, Object?> structure
    final uri = Map.fromEntries(avatarUrl.entries)['avatar_url'] as String?;

    if (uri == null) {
      return null;
    }

    /// grab media id from uri
    final [serverName, mediaId] = mxcToHttp(uri);

    int width = 40;
    int height = 40;

    final fileResponse = matrix.client.getContentThumbnail(
      serverName,
      mediaId,
      width,
      height,
    );

    return fileResponse;
  }
}

/// TODO: Refactor this to follow DRY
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

  /// Cancels [req] by leaving and forgetting the relationship room.
  ///
  /// The room is left on the server (`room.leave()`) and then removed from
  /// the local cache (`room.forget()`). Invalidates this provider so the UI
  /// updates immediately.
  Future<void> cancelRequest(PendingRequest req) async {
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

class MurmrEventNotifier extends AsyncNotifier<MurmrEvent> {
  MurmrEventNotifier(this.event);
  final MurmrEvent event;

  @override
  FutureOr<MurmrEvent> build() {
    // TODO: implement build
    return event;
  }

  Future<void> sendEvent(MurmrEvent event) async {
    final matrix = await ref.watch(matrixServiceProvider.future);

    /// --- Build the list of invitees ---
    final invitees = profileToIds(event.invitedUsers);

    /// NOTE: From the spec
    ///
    /// In order to prevent formatting abuse in room topics, clients SHOULD
    /// limit the length of topics during both entry and display, for instance,
    /// by capping the number of displayed lines. Additionally, clients SHOULD
    /// ignore things like headings and enumerations (or format them as regular text).

    await matrix.client.createRoom(
      invite: invitees,
      name: event.title,
      topic: event.description,

      /// Dump event JSON into room state event
      initialState: [
        StateEvent(
          content: event.toJson(),
          stateKey: "",
          type: "coop.murmr.event",
        ),
      ],

      /// Differentation for murmr events
      // creationContent: {
      //   "type": "coop.murmr.event"
      // },
    );
  }

  Future<List<MurmrEvent>> grabEvents() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <MurmrEvent>[];

    final rooms = matrix.client.rooms;

    /// --- Search through rooms ---
    for (final room in rooms) {
      if (room.isDirectChat) continue;

      /// Now parse the room into a Murmr Event
      final state = room.getState("coop.murmr.event");
      if (state == null) continue;

      events.add(MurmrEvent.fromRoom(room));
    }

    return events;
  }
}
