part of 'event_actions_provider.dart';

/// Writes that keep the room state events in step with the event data.
///
/// The details event and its minimal external-summary counterpart are always
/// written together, which is why they live behind [_syncStateEvent].
extension MurmrEventStateActions on MurmrEventActions {
  /// Persists updated event metadata to the Matrix room state.
  ///
  /// [roomId] — the Matrix room ID of the event to update.
  /// [event] — the updated event data to write as a state event.
  ///
  /// Also refreshes the minimal external summary state event (see
  /// [eventExternalSummaryStateEventType]) so hookshot/the public-link page
  /// stay in sync without needing the full event details.
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the home feed refreshes.
  ///
  /// Throws [MatrixException] if the server rejects the state update.
  Future<void> updateEvent(String roomId, MurmrEvent event) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    await matrix.client.setRoomStateWithKey(
      roomId,
      eventRoomType,
      eventDetailsStateEventType,
      event.toJson(),
    );
    await matrix.client.setRoomStateWithKey(
      roomId,
      eventRoomType,
      eventExternalSummaryStateEventType,
      event.toExternalSummaryJson(),
    );

    ref.invalidate(murmrEventsProvider);
  }

  /// Refreshes the `coop.murmr.event` state event JSON, and its minimal
  /// external summary counterpart, from the current room membership state.
  ///
  /// Called after any operation that changes room membership (join, leave,
  /// invite) so both state events stay in sync with the authoritative Matrix
  /// membership. The full details event is for in-app use; the summary event
  /// is the intentionally-public subset for hookshot/the public-link page —
  /// see [eventExternalSummaryStateEventType].
  ///
  /// [roomId] — the Matrix room ID to update.
  /// [client] — the Matrix client to use for the state write.
  ///
  /// Throws [MatrixException] if the server rejects the state update.
  Future<void> _syncStateEvent(String roomId, Client client) async {
    final room = client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');
    final snapshot = MurmrEvent.fromRoom(room);
    await client.setRoomStateWithKey(
      roomId,
      eventRoomType,
      eventDetailsStateEventType,
      snapshot.toJson(),
    );
    await client.setRoomStateWithKey(
      roomId,
      eventRoomType,
      eventExternalSummaryStateEventType,
      snapshot.toExternalSummaryJson(),
    );
  }

  /// Enables or disables the public, unauthenticated web link for this event.
  ///
  /// Writes `{version: 1, enabled: enabled}` to the dedicated
  /// [eventPublicLinkStateEventType] state event — kept separate from the
  /// event details and external summary so opting in is independently
  /// auditable. The murmr-website public event page must refuse to serve
  /// this event at all while this flag is not `true` (see
  /// https://github.com/oliverkiranbrown/murmr-website/issues/11).
  ///
  /// This is a standalone, immediate-effect write — not routed through the
  /// edit-draft flow — so a cancelled edit can never leave the organiser
  /// thinking they changed this when they didn't.
  ///
  /// [roomId] — the Matrix room ID of the event.
  /// [enabled] — whether a public link should be servable for this event.
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the UI reflects the
  /// new state immediately.
  ///
  /// Throws [MatrixException] if the server rejects the state update.
  Future<void> setPublicLinkEnabled(String roomId, bool enabled) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    await matrix.client.setRoomStateWithKey(
      roomId,
      eventRoomType,
      eventPublicLinkStateEventType,
      {'version': 1, 'enabled': enabled},
    );

    ref.invalidate(murmrEventsProvider);
  }
}
