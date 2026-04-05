import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/home_providers.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/friend_group.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/murmr_location.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
import 'package:hudl_mobile_app/utils/time_view.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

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

  /// Toggle invite status for a user
  void toggleInvite(Profile profile) {
    final exists = state.invitedUsers.any((p) => p.userId == profile.userId);

    if (exists) {
      final updated = state.invitedUsers
          .where((p) => p.userId != profile.userId)
          .toList();

      state = state.copyWith(invitedUsers: updated);
    } else {
      final updated = [...state.invitedUsers, profile];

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
      // Select: add all group members not yet in the list.
      final updated = List<Profile>.from(state.invitedUsers);
      for (final member in group.members) {
        if (!updated.any((p) => p.userId == member.userId)) {
          updated.add(member);
        }
      }
      state = state.copyWith(invitedUsers: updated);
    }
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

    await matrix.client.createRoom(
      creationContent: {"type": "coop.murmr.event"},
      initialState: [
        StateEvent(
          type: "coop.murmr.event",
          content: event.toJson(),
          stateKey: "coop.murmr.event.type",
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

  /// Accept an event invite by joining the room.
  Future<void> acceptEvent(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    await room.join();
    ref.invalidate(murmrEventsProvider);
  }

  /// Decline an event invite by leaving the room.
  ///
  /// [roomId] — the Matrix room ID of the event to decline.
  ///
  /// Intentionally does NOT call [room.forget]: the `Membership.leave` state
  /// is preserved on the server so the organiser can query declined attendees
  /// via `room.getParticipants([Membership.leave])`. The room is hidden from
  /// the invitee's own feed by the `Membership.leave` filter in
  /// [MurmrEventsNotifier].
  ///
  /// Side effect: invalidates [murmrEventsProvider] so the home feed refreshes.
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
  /// Side effect: invalidates [murmrEventsProvider] so the event list refreshes.
  ///
  /// Throws [MatrixException] if the server rejects an invite.
  Future<void> inviteUsersToEvent(String roomId, List<Profile> users) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    // Build a set of already-present member IDs so we don't double-invite.
    final existingIds = room
        .getParticipants([Membership.join, Membership.invite])
        .map((m) => m.id)
        .toSet();

    for (final user in users) {
      if (!existingIds.contains(user.userId)) {
        await room.invite(user.userId);
      }
    }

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

  /// Sends the hookshot webhook creation command into the event room.
  ///
  /// [roomId] — the Matrix room ID of the event room.
  /// [webhookName] — the name to assign to the webhook (passed to the bot
  ///   as `!hookshot webhook <webhookName>`).
  ///
  /// Invites the hookshot bot if it is not already in the room, waits for it
  /// to auto-join, promotes it to Moderator (power level 50), then sends the
  /// `!hookshot webhook` command and waits for the bot's URL reply.
  ///
  /// Throws [StateError] if the room is not found in the local cache.
  /// Throws [MatrixException] if the Matrix server rejects any request.
  /// Returns the webhook URL the bot posts in response, or `null` if the bot
  /// does not reply within 15 seconds.
  Future<String?> createWebhook(String roomId, String webhookName) async {
    const botId = '@hookshot:murmr.coop';
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    // Check if the bot has already joined so we don't invite it twice.
    final members = room.getParticipants([Membership.join, Membership.invite]);
    final botAlreadyPresent = members.any((m) => m.id == botId);

    if (!botAlreadyPresent) {
      await room.invite(botId);

      // Poll the server until the bot has joined. requestParticipants() fetches
      // live membership from Synapse rather than relying on the local cache,
      // so it catches appservice auto-joins that may not arrive via sync in time.
      const pollInterval = Duration(seconds: 1);
      const maxAttempts = 15;
      var botJoined = false;
      for (var i = 0; i < maxAttempts; i++) {
        await Future.delayed(pollInterval);
        final live = await room.requestParticipants([Membership.join]);
        if (live.any((m) => m.id == botId)) {
          botJoined = true;
          break;
        }
      }
      if (!botJoined) {
        throw StateError('Hookshot bot did not join room $roomId within 15s');
      }
    }

    // Promote hookshot to Moderator so it can write webhook state events.
    // room.setPower reads the current power levels from the SDK cache and
    // merges safely, preserving all existing user entries.
    print(
      '[hookshot-debug] current power_levels=${room.getState('m.room.power_levels')?.content}',
    );
    try {
      await room.setPower(botId, 50);
      print('[hookshot-debug] power level set successfully');
    } catch (e, st) {
      print('[hookshot-debug] setPower FAILED: $e\n$st');
    }
    print('[hookshot-debug] sending webhook command');

    // Listen for the bot's URL reply BEFORE sending the command.
    final urlCompleter = Completer<String?>();
    final urlSub = matrix.client.onTimelineEvent.stream
        .where((event) => event.roomId == roomId)
        .listen((event) {
          print(
            '[hookshot-debug] sender=${event.senderId} '
            'type=${event.type} '
            'stateKey=${event.stateKey} '
            'content=${event.content}',
          );
          if (event.senderId != botId) return;
          if (event.type != 'm.room.message') return;
          final body = event.content['body'] as String?;
          if (body == null) return;
          final match = RegExp(r'https://\S+').firstMatch(body);
          if (match != null && !urlCompleter.isCompleted) {
            urlCompleter.complete(match.group(0));
          }
        });

    await room.sendTextEvent('!hookshot webhook $webhookName');

    final url = await urlCompleter.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        print('Hookshot did not respond within 15s for room $roomId');
        return null;
      },
    );

    await urlSub.cancel();
    print('Hookshot webhook URL for $roomId: $url');
    return url;
  }
}
