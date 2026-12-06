part of 'friendship_provider.dart';

// The write side of [relationshipProvider]: send, accept, end or cancel a
// friendship. Split out so the notifier file keeps the status derivation in
// [RelationshipNotifier.build].

/// Friendship mutations, shared by every [RelationshipNotifier].
///
/// Declares the two members it needs from the notifier — [userId] and
/// [findRelationshipRoom] — because a mixin cannot see the fields of the class
/// it is mixed into.
mixin RelationshipActions on AsyncNotifier<FriendshipStatus> {
  /// User ID of the other party in this relationship.
  String get userId;

  /// The 1-on-1 relationship room shared with [userId], or null if none exists.
  Future<Room?> findRelationshipRoom();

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

    final room = await findRelationshipRoom();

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

    final room = await findRelationshipRoom();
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

    final room = await findRelationshipRoom();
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
}
