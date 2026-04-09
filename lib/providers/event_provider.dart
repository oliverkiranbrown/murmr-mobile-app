import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/home_providers.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/friend_group.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/murmr_location.dart';
import 'package:hudl_mobile_app/utils/murmr_profile.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
import 'package:hudl_mobile_app/utils/time_view.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

// Re-exported from murmr_event.dart — defined there so MurmrEvent.fromRoom
// can use it without importing event_provider.
export 'package:hudl_mobile_app/utils/murmr_event.dart'
    show externalInviteBotId;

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

  /// Toggle invite status for a user.
  ///
  /// [profile] — a native Matrix [Profile] from the contact picker. It is
  /// wrapped as a [MurmrProfile] before being added to [MurmrEvent.invitedUsers].
  ///
  /// If the user is already in the list (matched by Matrix user ID), they are
  /// removed; otherwise they are added.
  void toggleInvite(Profile profile) {
    final exists = state.invitedUsers.any((p) => p.userId == profile.userId);

    if (exists) {
      final updated = state.invitedUsers
          .where((p) => p.userId != profile.userId)
          .toList();
      state = state.copyWith(invitedUsers: updated);
    } else {
      final murmrProfile = MurmrProfile.fromMatrixProfile(profile);
      final updated = [...state.invitedUsers, murmrProfile];
      state = state.copyWith(invitedUsers: updated);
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
    final memberIds = group.members.map((m) => m.userId).toSet();
    final anyInvited = state.invitedUsers.any(
      (u) => memberIds.contains(u.userId),
    );

    if (anyInvited) {
      // Deselect: remove every group member that is currently invited.
      state = state.copyWith(
        invitedUsers: state.invitedUsers
            .where((u) => !memberIds.contains(u.userId))
            .toList(),
      );
    } else {
      // Select: add all group members not yet in the list, wrapping each
      // Matrix Profile as a MurmrProfile.
      final updated = List<MurmrProfile>.from(state.invitedUsers);
      for (final member in group.members) {
        if (!updated.any((p) => p.userId == member.userId)) {
          updated.add(MurmrProfile.fromMatrixProfile(member));
        }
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

  /// Reset entire event form
  void reset() {
    state = const MurmrEvent();
  }
}

/// Returns `true` if [event] overlaps the time window for [selectedDate] / [timeView].
///
/// - [TimeView.day]: event's date range (startDate…endDate, or startDate alone)
///   must contain [selectedDate].
/// - [TimeView.week]: event's date range must overlap the ISO week (Mon–Sun)
///   containing [selectedDate].
/// - [TimeView.month]: always returns `true` (not yet implemented).
/// - Null [MurmrEvent.startDate]: always returns `true` (legacy data safety).
bool _eventMatchesWindow(
  MurmrEvent event,
  DateTime selectedDate,
  TimeView timeView,
) {
  final start = event.startDate;
  if (start == null) return true;

  final startDay = DateTime(start.year, start.month, start.day);
  final rawEnd = event.endDate;
  final endDay = rawEnd != null
      ? DateTime(rawEnd.year, rawEnd.month, rawEnd.day)
      : startDay;

  switch (timeView) {
    case TimeView.day:
      final day = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
      );
      return !startDay.isAfter(day) && !endDay.isBefore(day);
    case TimeView.week:
      final weekStart = DateFormatter.mondayOf(selectedDate);
      final weekEnd = weekStart.add(const Duration(days: 6));
      return !startDay.isAfter(weekEnd) && !endDay.isBefore(weekStart);
    case TimeView.month:
      return true;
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

  Future<List<(MurmrEvent, String, bool, bool)>> _grabEvents() async {
    ref.watch(matrixSyncProvider);
    final selectedDate = ref.watch(dayProvider);
    final timeView = ref.watch(timeViewProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <(MurmrEvent, String, bool, bool)>[];

    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final eventState = room.getState("m.room.create");
      final type = eventState?.content["type"];

      if (type != "coop.murmr.event") continue;

      // Skip rooms this user has declined — leave membership is preserved on
      // the server so the organiser can query it, but we hide them from the
      // invitee's feed.
      if (room.membership == Membership.leave) continue;

      final canEdit = eventState?.content["creator"] == matrix.client.userID;
      final hasAccepted = room.membership == Membership.join;

      final event = MurmrEvent.fromRoom(room);

      events.add((event, room.id, canEdit, hasAccepted));
    }

    // Filter to only events overlapping the selected time window.
    return events
        .where((t) => _eventMatchesWindow(t.$1, selectedDate, timeView))
        .toList();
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
/// state events (including incoming `coop.murmr.external_rsvp` RSVPs).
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

  /// Creates a new murmr event room.
  ///
  /// [event] — the event data to persist as Matrix room state.
  ///
  /// Side effects: resets [eventDraftProvider], invalidates [murmrEventsProvider],
  /// and navigates the creation drawer back to the input-details page.
  ///
  /// Throws [MatrixException] if the server rejects room creation.
  Future<void> sendEvent(MurmrEvent event) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    final invitees = profileToIds(event.invitedUsers);

    // Always invite the hookshot bot so it can write state events for external
    // invite lookups. It auto-joins via the appservice registration.
    invitees.add(externalInviteBotId);

    // Stamp the current user as the sole organiser before persisting.
    final eventWithOrganiser = event.copyWith(
      organisers: [matrix.client.userID!],
    );

    await matrix.client.createRoom(
      creationContent: {"type": "coop.murmr.event"},
      initialState: [
        StateEvent(
          type: "coop.murmr.event",
          content: eventWithOrganiser.toJson(),
          stateKey: "coop.murmr.event.type",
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
          type: "coop.murmr.external_rsvp",
          stateKey: "",
          content: {
            "version": 1,
            "description":
                "Seed event. Individual RSVPs are keyed by phone or UUID.",
          },
        ),
      ],
      invite: invitees,
      name: event.title,
      topic: event.description,
    );

    /// --- Reset event form
    ref.read(eventDraftProvider.notifier).reset();

    /// refresh event list after sending
    ref.invalidate(murmrEventsProvider);

    ref
        .read(eventCreationPageProvider.notifier)
        .goTo(EventDrawerPage.inputDetails);
  }

  /// Persists updated event metadata to the Matrix room state.
  ///
  /// [roomId] — the Matrix room ID of the event to update.
  /// [event] — the updated event data to write as a state event.
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the home feed refreshes.
  ///
  /// Throws [MatrixException] if the server rejects the state update.
  Future<void> updateEvent(String roomId, MurmrEvent event) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    await matrix.client.setRoomStateWithKey(
      roomId,
      "coop.murmr.event",
      "coop.murmr.event.type",
      event.toJson(),
    );

    ref.invalidate(murmrEventsProvider);
  }

  /// Refreshes the `coop.murmr.event` state event JSON from the current room
  /// membership state.
  ///
  /// Called after any operation that changes room membership (join, leave,
  /// invite) so the state event — which is read by the Next.js website — stays
  /// in sync with the authoritative Matrix membership.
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
      "coop.murmr.event",
      "coop.murmr.event.type",
      snapshot.toJson(),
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
      'coop.murmr.event',
      'coop.murmr.event.type',
      snapshot.toJson(),
    );

    ref.invalidate(murmrEventsProvider);
  }

  /// Decline an event invite by leaving the room.
  ///
  /// [roomId] — the Matrix room ID of the event to decline.
  ///
  /// Intentionally does NOT call [room.forget]: the `Membership.leave` state
  /// is preserved on the server so the organiser can query declined attendees.
  /// The room is hidden from the invitee's own feed by the `Membership.leave`
  /// filter in [MurmrEventsNotifier].
  ///
  /// The state event is written BEFORE [room.leave] because once the user has
  /// left, they no longer have write access to the room. The declining user's
  /// membership is moved manually from invited/accepted to declined in the
  /// snapshot — the local cache still shows them as a member at this point,
  /// so we cannot rely on [MurmrEvent.fromRoom] to reflect the leave yet.
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the home feed refreshes.
  ///
  /// Throws [MatrixException] if the server rejects the state update or leave.
  Future<void> declineEvent(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    final currentUserId = matrix.client.userID!;

    // Build the snapshot now, while still a member with write access.
    // Manually move self from invited/accepted → declined because the local
    // cache still reflects pre-leave membership at this point.
    final current = MurmrEvent.fromRoom(room);
    final selfMember = room.unsafeGetUserFromMemoryOrFallback(currentUserId);
    final selfProfile = MurmrProfile(
      identities: [
        MurmrIdentity(
          source: MurmrIdentitySource.matrix,
          matrixUserId: currentUserId,
          displayName: selfMember.displayName ?? currentUserId,
          avatarUrl: selfMember.avatarUrl,
          rsvpStatus: RsvpStatus.declined,
          rsvpAt: DateTime.now(),
        ),
      ],
    );
    final updated = current.copyWith(
      invitedUsers: current.invitedUsers
          .where((p) => p.userId != currentUserId)
          .toList(),
      acceptedUsers: current.acceptedUsers
          .where((p) => p.userId != currentUserId)
          .toList(),
      declinedUsers: [
        ...current.declinedUsers.where((p) => p.userId != currentUserId),
        selfProfile,
      ],
    );

    await matrix.client.setRoomStateWithKey(
      roomId,
      'coop.murmr.event',
      'coop.murmr.event.type',
      updated.toJson(),
    );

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
