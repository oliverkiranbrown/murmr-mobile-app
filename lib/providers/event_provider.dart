import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/providers/home_providers.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/utils/friend_group.dart';
import 'package:murmr_mobile_app/utils/murmr_event.dart';
import 'package:murmr_mobile_app/utils/murmr_location.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:murmr_mobile_app/utils/profile_id_map.dart';
import 'package:murmr_mobile_app/utils/matrix_room_types.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

// Re-exported from murmr_event.dart — defined there so MurmrEvent.fromRoom
// can use it without importing event_provider.
export 'package:murmr_mobile_app/utils/murmr_event.dart'
    show externalInviteBotId;

/// Holds an optional set of Matrix user IDs to filter events by.
///
/// When non-null, the home screen shows only events where at least one of the
/// given user IDs is an invitee or attendee. Set via [filterByUsers] from the
/// contacts screen; cleared via [clear].
final eventFilterProvider = NotifierProvider<EventFilterNotifier, Set<String>?>(
  EventFilterNotifier.new,
);

/// Notifier for [eventFilterProvider].
class EventFilterNotifier extends Notifier<Set<String>?> {
  @override
  Set<String>? build() => null;

  /// Sets the filter to show only events involving [userIds].
  void filterByUsers(Set<String> userIds) {
    state = userIds;
  }

  /// Clears the filter so all events are shown.
  void clear() {
    state = null;
  }
}

final eventDraftProvider =
    NotifierProvider.autoDispose<EventDraftNotifier, MurmrEvent>(
      EventDraftNotifier.new,
    );

class EventDraftNotifier extends Notifier<MurmrEvent> {
  MurmrEvent? _initialEvent;

  void setInitialEvent(MurmrEvent event) {
    _initialEvent = event;
  }

  @override
  MurmrEvent build() {
    if (_initialEvent != null) {
      return _initialEvent!.copyWith();
    }
    return const MurmrEvent();
  }

  // -----------------------
  // Build from event
  // -----------------------
  void fromEvent(MurmrEvent event) {
    state = event.copyWith();
  }

  // -----------------------
  // Metadata
  // -----------------------

  void setTitle(String value) {
    state = state.copyWith(title: value);
  }

  void setDescription(String value) {
    state = state.copyWith(description: value);
  }

  /// Updates the location of the draft event.
  ///
  /// [value] — the selected [MurmrLocation], or `null` to clear the location.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setLocation(MurmrLocation? value) {
    state = state.copyWith(location: value);
  }

  // -----------------------
  // Link
  // -----------------------

  /// Updates the external link URL of the draft event.
  ///
  /// [value] — the URL string, or empty string to clear.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setLinkUrl(String value) {
    state = state.copyWith(linkUrl: value);
  }

  /// Updates the display label for the external link.
  ///
  /// [value] — the label string, or empty string to clear.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setLinkLabel(String value) {
    state = state.copyWith(linkLabel: value);
  }

  // -----------------------
  // Dates
  // -----------------------

  void setStartDate(DateTime value) {
    state = state.copyWith(startDate: value);
  }

  void setStartTime(TimeOfDay value) {
    state = state.copyWith(startTime: value);
  }

  void setEndDate(DateTime value) {
    state = state.copyWith(endDate: value);
  }

  void setEndTime(TimeOfDay value) {
    state = state.copyWith(endTime: value);
  }

  void toggleEndTime() {
    state = state.copyWith(hasEndTime: !state.hasEndTime);
  }

  // -----------------------
  // Invited users
  // -----------------------

  /// Toggles [profile] in the invite list.
  ///
  /// [profile] — a [MurmrProfile] from the contact picker.
  ///
  /// If the profile is already in the list (matched via [MurmrProfile.==]),
  /// it is removed; otherwise it is appended.
  void toggleInvite(MurmrProfile profile) {
    final exists = state.invitedUsers.any((p) => p == profile);
    if (exists) {
      state = state.copyWith(
        invitedUsers: state.invitedUsers.where((p) => p != profile).toList(),
      );
    } else {
      state = state.copyWith(invitedUsers: [...state.invitedUsers, profile]);
    }
  }

  /// Toggles all members of [group] in the invite list.
  ///
  /// If **any** member of [group] is currently in [invitedUsers], removes all
  /// of them (the group is considered "selected" and this is a deselect).
  /// Otherwise, adds all group members not yet invited (bulk-invite).
  ///
  /// [group] is the [FriendGroup] to toggle.
  ///
  /// Individual members remain separately toggleable via [toggleInvite] after
  /// a group has been selected.
  void toggleInviteGroup(FriendGroup group) {
    // Mirror the UI check: a group is "selected" only when every member is
    // invited, so tapping it deselects (removes all). If some or none are
    // invited, tapping selects (adds the missing members).
    final allInvited =
        group.members.isNotEmpty &&
        group.members.every((m) => state.invitedUsers.contains(m));

    if (allInvited) {
      // Deselect: remove every group member that is currently invited.
      state = state.copyWith(
        invitedUsers: state.invitedUsers
            .where((u) => !group.members.contains(u))
            .toList(),
      );
    } else {
      // Select: add all group members not yet in the list.
      final updated = List<MurmrProfile>.from(state.invitedUsers);
      for (final member in group.members) {
        if (!updated.contains(member)) updated.add(member);
      }
      state = state.copyWith(invitedUsers: updated);
    }
  }

  /// Removes [profile] from the invite list.
  ///
  /// Used by the invited-users list UI to deselect an already-invited
  /// [MurmrProfile]. Matches by [MurmrProfile.matrixUserId] if available,
  /// otherwise by [MurmrProfile.phoneNumber].
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void removeInvite(MurmrProfile profile) {
    state = state.copyWith(
      invitedUsers: state.invitedUsers.where((p) {
        final id = profile.matrixUserId ?? profile.phoneNumber;
        if (id == null) return p != profile;
        return p.matrixUserId != id && p.phoneNumber != id;
      }).toList(),
    );
  }

  /// Remove all invites
  void clearInvites() {
    state = state.copyWith(invitedUsers: []);
  }

  /// Sets whether attendees can see the full RSVP breakdown.
  ///
  /// [value] — `true` (default) makes the breakdown visible to all joined
  /// members; `false` restricts it to the organiser only.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setRsvpVisibility(bool value) {
    state = state.copyWith(rsvpVisibility: value);
  }

  /// Sets whether this event will have a public, unauthenticated web link.
  ///
  /// Only meaningful during event creation, before [MurmrEventActions.sendEvent]
  /// writes the draft's [MurmrEvent.isPubliclyShared] into `initialState` —
  /// see [MurmrEvent.toPublicLinkJson]. For an existing event, this flag is
  /// changed via the standalone `MurmrEventActions.setPublicLinkEnabled` on
  /// the event's own screen instead, not through this draft.
  ///
  /// [value] — `false` (default) keeps the event link-free.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setPublicLinkEnabled(bool value) {
    state = state.copyWith(isPubliclyShared: value);
  }

  /// Reset entire event form
  void reset() {
    state = const MurmrEvent();
  }
}

/// Tuple: (event, roomId, canEdit, hasAccepted)
/// - canEdit: true if current user created the event
/// - hasAccepted: true if current user has joined the room (auto-true for creator)
final murmrEventsProvider =
    AsyncNotifierProvider.autoDispose<
      MurmrEventsNotifier,
      List<(MurmrEvent, String, bool, bool)>
    >(MurmrEventsNotifier.new);

class MurmrEventsNotifier
    extends AsyncNotifier<List<(MurmrEvent, String, bool, bool)>> {
  @override
  Future<List<(MurmrEvent, String, bool, bool)>> build() async {
    return await _grabEvents();
  }

  /// Fetches all murmr event rooms from the local Matrix cache.
  ///
  /// Returns every non-declined event room as a tuple of
  /// (event, roomId, canEdit, hasAccepted), unsorted. The home screen's
  /// grouping layer handles sorting and sectioning by time view.
  ///
  /// Rebuilds on every [matrixSyncProvider] tick so new/updated events appear
  /// immediately. Does NOT watch [dayProvider] or [timeViewProvider] — date
  /// filtering is intentionally removed; all events are returned and the UI
  /// groups them into sections.
  Future<List<(MurmrEvent, String, bool, bool)>> _grabEvents() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <(MurmrEvent, String, bool, bool)>[];

    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final eventState = room.getState("m.room.create");
      final type = eventState?.content["type"];

      if (type != eventRoomType) continue;

      // Skip rooms this user has declined — leave membership is preserved on
      // the server so the organiser can query it, but we hide them from the
      // invitee's feed.
      if (room.membership == Membership.leave) continue;

      final canEdit = eventState?.content["creator"] == matrix.client.userID;
      final hasAccepted = room.membership == Membership.join;

      final event = MurmrEvent.fromRoom(room);

      events.add((event, room.id, canEdit, hasAccepted));
    }

    return events;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_grabEvents);
  }
}

/// Live [MurmrEvent] for a single room, rebuilt on every Matrix sync tick.
///
/// [roomId] — the Matrix room ID (e.g. `!abc:murmr.coop`).
///
/// Returns `null` if the room is not found in the local cache (e.g. user
/// was kicked). Falls back gracefully in the UI via `valueOrNull ?? snapshot`.
///
/// Watches [matrixSyncProvider] so it rebuilds whenever a sync delivers new
/// state events (including incoming `coop.murmr.event.external_rsvp` RSVPs).
final eventDetailProvider = AsyncNotifierProvider.autoDispose
    .family<EventDetailNotifier, MurmrEvent?, String>(EventDetailNotifier.new);

class EventDetailNotifier extends AsyncNotifier<MurmrEvent?> {
  EventDetailNotifier(this.roomId);
  final String roomId;

  @override
  Future<MurmrEvent?> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) return null;
    return MurmrEvent.fromRoom(room);
  }
}

/// Don't hold state, just send actions off
final murmrEventActionsProvider = Provider<MurmrEventActions>((ref) {
  return MurmrEventActions(ref);
});

class MurmrEventActions {
  MurmrEventActions(this.ref);
  final Ref ref;

  /// Creates a new murmr event room and returns the new Matrix room ID.
  ///
  /// [event] — the event data to persist as Matrix room state.
  ///
  /// Side effects: resets [eventDraftProvider] and invalidates
  /// [murmrEventsProvider]. Navigation after sending is the caller's
  /// responsibility.
  ///
  /// Returns the Matrix room ID of the newly created room.
  ///
  /// Throws [MatrixException] if the server rejects room creation.
  Future<String> sendEvent(MurmrEvent event) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    /// If users have a matrix account, invite them.
    final matrixInvitees = profileToMatrixIds(event.invitedUsers);

    // Always invite the hookshot bot so it can write state events for external
    // invite lookups. It auto-joins via the appservice registration.
    matrixInvitees.add(externalInviteBotId);

    // Stamp the current user as the sole organiser before persisting.
    final eventWithOrganiser = event.copyWith(
      organisers: [matrix.client.userID!],
    );

    final roomId = await matrix.client.createRoom(
      creationContent: {"type": eventRoomType},
      initialState: [
        StateEvent(
          type: eventRoomType,
          content: eventWithOrganiser.toJson(),
          stateKey: eventDetailsStateEventType,
        ),
        // Minimal public-safe projection (title/schedule/location/RSVP count)
        // for hookshot and the Next.js public-link page — see
        // eventExternalSummaryStateEventType for why this is data
        // minimisation, not a hard access boundary.
        StateEvent(
          type: eventRoomType,
          content: eventWithOrganiser.toExternalSummaryJson(),
          stateKey: eventExternalSummaryStateEventType,
        ),
        // Grant the hookshot bot power level 50 so it can write state events.
        // state_default is 50 in Matrix defaults, so this is the minimum required.
        // All other power level defaults are preserved explicitly because
        // including m.room.power_levels in initialState replaces the server default.
        StateEvent(
          type: "m.room.power_levels",
          stateKey: "",
          content: {
            "users": {matrix.client.userID!: 100, externalInviteBotId: 50},
            "users_default": 0,
            "events_default": 0,
            "state_default": 50,
            "ban": 50,
            "kick": 50,
            "redact": 50,
            "invite": 0,
          },
        ),
        // Seed the external-RSVP state event type so the Next.js site can
        // detect that this room supports external RSVPs without waiting for
        // the first real RSVP to arrive.  Individual RSVPs are written as
        // separate state events keyed by phone number or UUID (stateKey != "").
        // This init entry (stateKey == "") is skipped when reading RSVPs in
        // MurmrEvent.fromRoom().
        StateEvent(
          type: rsvpStateEventType,
          stateKey: "",
          content: {
            "version": 1,
            "description":
                "Seed event. Individual RSVPs are keyed by phone or UUID.",
          },
        ),
        // Persist the organiser's "Public link" choice from the creation
        // drawer — off by default. See eventPublicLinkStateEventType.
        StateEvent(
          type: eventRoomType,
          stateKey: eventPublicLinkStateEventType,
          content: eventWithOrganiser.toPublicLinkJson(),
        ),
      ],
      invite: matrixInvitees,
      name: event.title,
      topic: event.description,
    );

    ref.read(eventDraftProvider.notifier).reset();
    ref.invalidate(murmrEventsProvider);

    return roomId;
  }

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
  /// [users] — profiles to invite. Users who are already joined or invited are
  ///   silently skipped.
  ///
  /// After all invites are sent, refreshes the `coop.murmr.event` state event
  /// so the Next.js website reflects the updated invite list.
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the event list refreshes.
  ///
  /// Throws [MatrixException] if the server rejects an invite or state update.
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
