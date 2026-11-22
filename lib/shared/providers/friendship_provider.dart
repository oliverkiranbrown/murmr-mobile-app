import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/user_status.dart';

final matrixRoomStateProvider = StreamProvider<void>((ref) async* {
  final matrix = await ref.watch(matrixServiceProvider.future);

  yield* matrix.client.onRoomState.stream;
});

final relationshipProvider = AsyncNotifierProvider.autoDispose
    .family<RelationshipNotifier, FriendshipStatus, String>(
      RelationshipNotifier.new,
    );

class RelationshipNotifier extends AsyncNotifier<FriendshipStatus> {
  RelationshipNotifier(this.userId);
  final String userId;

  @override
  FutureOr<FriendshipStatus> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    // Scan relationship rooms with a broader membership filter that includes
    // Membership.leave. The default getParticipants() filter excludes leave,
    // which means we would not detect a room where the other user has already
    // left (orphaned room). Detecting that case lets us:
    //   (a) return noRelationship immediately instead of showing nothing, and
    //   (b) schedule cleanup of the orphaned room so it cannot shadow a future
    //       relationship room if the two users re-connect later.
    const broadFilter = [
      Membership.join,
      Membership.invite,
      Membership.knock,
      Membership.leave,
    ];

    Room? room;
    for (final r in matrix.client.rooms) {
      final type = r.getState('m.room.create')?.content['type'] as String?;
      if (type != relationshipRoomType) continue;

      final members = r.getParticipants(broadFilter);
      if (members.length == 2 && members.any((m) => m.id == userId)) {
        room = r;
        break;
      }
    }

    if (room == null) return FriendshipStatus.noRelationship;

    final members = room.getParticipants(broadFilter);
    final me = members.firstWhere((m) => m.id == matrix.client.userID);
    final other = members.firstWhere((m) => m.id != matrix.client.userID);

    // The other user left — they ended the friendship from their side.
    // Schedule cleanup of this now-orphaned room so it cannot interfere with
    // a future relationship scan (e.g. if they later re-add us, a new room
    // will be created and we must not find this dead one first).
    // We use Future.microtask so this side-effect runs after build() returns
    // its value, keeping the build function pure.
    if (other.membership == Membership.leave) {
      final deadRoom = room;
      unawaited(Future.microtask(() async {
        try {
          await deadRoom.leave();
        } catch (_) {
          // Already left — safe to ignore.
        }
        try {
          await deadRoom.forget();
        } catch (_) {
          // Already forgotten — safe to ignore.
        }
        ref.invalidateSelf();
      }));
      return FriendshipStatus.noRelationship;
    }

    if (me.membership == Membership.invite) {
      return FriendshipStatus.recievedRequestCanRespond;
    }
    if (other.membership == Membership.invite) {
      return FriendshipStatus.sentRequestAwaitingResponse;
    }
    if (me.membership == Membership.join &&
        other.membership == Membership.join) {
      return FriendshipStatus.friends;
    }

    return FriendshipStatus.noRelationship;
  }

  /// Sends a friendship request to [userId] by creating a relationship room.
  ///
  /// Creates a `coop.murmr.relationship` room, marks it as a direct chat in
  /// the user's `m.direct` account data (per Matrix spec §10.5.1), and
  /// invites [userId] — all in a single `createRoom` call. Invitation via
  /// the `invite` parameter is atomic with room creation; no second invite
  /// is needed.
  ///
  /// Throws [StateError] if a relationship already exists with [userId].
  Future<void> sendRequest() async {
    if (state.value != FriendshipStatus.noRelationship) {
      throw StateError('A relationship already exists with $userId');
    }

    final matrix = await ref.read(matrixServiceProvider.future);

    final roomId = await matrix.client.createRoom(
      creationContent: {'type': relationshipRoomType},
      /// Could add the custom state event here
      invite: [userId],
      isDirect: true,
    );

    final room = matrix.client.getRoomById(roomId);
    if (room == null) {
      throw StateError('Room $roomId not found after creation');
    }

    // Persist the DM flag in m.direct account data so the room is recognised
    // as a direct chat by all Matrix clients. isDirect: true in createRoom is
    // only a server hint; the SDK's addToDirectChat() writes the account data.
    await room.addToDirectChat(userId);

    ref.invalidateSelf();
  }

  /// Accept a request from a user
  Future<void> acceptRequest() async {
    final relationship = state.value;

    if (relationship != FriendshipStatus.recievedRequestCanRespond) {
      throw StateError(
        'The relationship with $userId is $relationship while trying to accept a request',
      );
    }

    final room = await _findRelationshipRoom();

    if (room == null) {
      throw StateError('Room with $userId cannot be found');
    }

    await room.join();

    ref.invalidateSelf();
  }

  /// Ends an existing friendship with [userId].
  ///
  /// Leaves and forgets the relationship room. The other user will receive a
  /// `m.room.member` leave event on their next sync. Their [relationshipProvider]
  /// will detect `other.membership == Membership.leave` via the broad participant
  /// filter in [build], return [FriendshipStatus.noRelationship], and schedule
  /// auto-cleanup of the now-orphaned room on their side.
  ///
  /// Throws [StateError] if the current relationship is not [FriendshipStatus.friends].
  Future<void> unfriend() async {
    if (state.value != FriendshipStatus.friends) {
      throw StateError('Cannot unfriend: not currently friends with $userId');
    }

    final room = await _findRelationshipRoom();
    if (room == null) {
      throw StateError('No relationship room found for $userId');
    }

    await room.leave();
    await room.forget();

    ref.invalidateSelf();
  }

  /// Cancels or declines a pending friendship request.
  ///
  /// Handles both directions:
  /// - Outgoing (`sentRequestAwaitingResponse`): kicks the other user to revoke
  ///   their invite, then leaves and forgets the room.
  /// - Incoming (`recievedRequestCanRespond`): declines the received request
  ///   by leaving and forgetting the room.
  ///
  /// Throws [StateError] if no relationship room exists or if the current
  /// state does not represent a pending request.
  Future<void> cancelUserRequest() async {
    final relationship = state.value;

    if (relationship == null) {
      throw StateError('No relationship state found for $userId');
    }

    if (relationship != FriendshipStatus.sentRequestAwaitingResponse &&
        relationship != FriendshipStatus.recievedRequestCanRespond) {
      throw StateError(
        'Cannot cancel: relationship with $userId is $relationship',
      );
    }

    final room = await _findRelationshipRoom();
    if (room == null) {
      throw StateError('No relationship room found for $userId');
    }

    // Kick the other user to revoke their invite and prevent stale invites.
    if (relationship == FriendshipStatus.sentRequestAwaitingResponse) {
      await room.kick(userId);
    }

    await room.leave();
    await room.forget();

    ref.invalidateSelf();
  }

  Future<Room?> _findRelationshipRoom() async {
    ref.read(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final create = room.getState('m.room.create');

      final type = create?.content['type'];

      if (type != relationshipRoomType) {
        continue;
      }

      final members = room.getParticipants();

      if (members.length != 2) continue;

      if (members.any((m) => m.id == userId)) {
        return room;
      }
    }

    return null;
  }
}
