part of 'event_actions_provider.dart';

/// RSVP and membership actions on an existing event room.
///
/// Kept as an extension in a part file, rather than a second class, so the
/// nine call sites keep using [murmrEventActionsProvider] unchanged.
extension MurmrEventRsvpActions on MurmrEventActions {
  /// Accept an event invite by joining the room.
  ///
  /// [roomId] — the Matrix room ID of the event to accept.
  ///
  /// After joining, fetches fresh membership from the server (so the local
  /// cache reflects the join before we read it), then writes the updated
  /// `coop.murmr.event` state event. This works without the organiser being
  /// online because event rooms grant all members write access to the
  /// `coop.murmr.event` state event type (power level 0, set at room creation).
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the home feed refreshes.
  ///
  /// Throws [MatrixException] if the server rejects the join or state update.
  Future<void> acceptEvent(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    await room.join();

    // Fetch fresh membership from the server — the local cache may still show
    // the pre-join state immediately after room.join() returns.
    await room.requestParticipants(
      [Membership.join, Membership.invite, Membership.leave],
      true,
      true,
    );

    final snapshot = MurmrEvent.fromRoom(room);
    await matrix.client.setRoomStateWithKey(
      roomId,
      eventRoomType,
      eventDetailsStateEventType,
      snapshot.toJson(),
    );
    await matrix.client.setRoomStateWithKey(
      roomId,
      eventRoomType,
      eventExternalSummaryStateEventType,
      snapshot.toExternalSummaryJson(),
    );

    ref.invalidate(murmrEventsProvider);
  }

  /// Decline an event invite by leaving the room.
  ///
  /// [roomId] — the Matrix room ID of the event to decline.
  ///
  /// Intentionally does NOT call [room.forget]: the `Membership.leave` state
  /// is preserved on the server so the organiser can see declined attendees.
  /// The room is hidden from the invitee's own feed by the `Membership.leave`
  /// filter in [MurmrEventsNotifier]. The organiser's [MurmrEvent.fromRoom]
  /// reads `Membership.leave` members directly from Matrix room state and maps
  /// them to [RsvpStatus.declined] — no extra state event write is needed.
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the home feed refreshes.
  ///
  /// Throws [MatrixException] if the server rejects the leave request.
  Future<void> declineEvent(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    await room.leave();
    ref.invalidate(murmrEventsProvider);
  }

  /// Invites [users] to an existing event room, skipping anyone already present.
  ///
  /// [roomId] — the Matrix room ID of the event.
  /// [users] — profiles to invite. Only profiles with a [MurmrProfile.matrixUserId]
  ///   are sent as Matrix invites; web-RSVP-only profiles are skipped here.
  ///   Users who are already joined or invited are silently skipped.
  ///
  /// After all invites are sent, refreshes the `coop.murmr.event` state event
  /// so the Next.js website reflects the updated invite list.
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the event list refreshes.
  ///
  /// Throws [MatrixException] if the server rejects an invite or state update.
  Future<void> inviteUsersToEvent(
    String roomId,
    List<MurmrProfile> users,
  ) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    // Build a set of already-present member IDs so we don't double-invite.
    final existingIds = room
        .getParticipants([Membership.join, Membership.invite])
        .map((m) => m.id)
        .toSet();

    for (final user in users) {
      final matrixId = user.matrixUserId;
      // Skip web-RSVP-only profiles that have no Matrix account yet.
      if (matrixId != null && !existingIds.contains(matrixId)) {
        await room.invite(matrixId);
      }
    }

    await _syncStateEvent(roomId, matrix.client);
    ref.invalidate(murmrEventsProvider);
  }

  /// Cancel an event (creator only): kick all other members, then leave and forget.
  Future<void> cancelEvent(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    final members = room.getParticipants([Membership.join, Membership.invite]);
    for (final member in members) {
      if (member.id == matrix.client.userID) continue;
      await room.kick(member.id);
    }

    await room.leave();
    await room.forget();
    ref.invalidate(murmrEventsProvider);
  }
}
