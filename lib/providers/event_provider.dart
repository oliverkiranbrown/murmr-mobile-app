import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/friend_group.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/murmr_location.dart';
import 'package:hudl_mobile_app/utils/pixel_art_generator.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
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

  Future<List<(MurmrEvent, String, bool, bool)>> _grabEvents() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <(MurmrEvent, String, bool, bool)>[];

    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final eventState = room.getState("m.room.create");
      final type = eventState?.content["type"];

      if (type != "coop.murmr.event") continue;

      final canEdit = eventState?.content["creator"] == matrix.client.userID;
      final hasAccepted = room.membership == Membership.join;

      await room.postLoad();

      var event = MurmrEvent.fromRoom(room);

      if (!room.participantListComplete) {
        final invitedUsers = room
            .getParticipants()
            .map(
              (user) => Profile(
                userId: user.id,
                displayName: user.displayName,
                avatarUrl: user.avatarUrl,
              ),
            )
            .toList();
        event = event.copyWith(invitedUsers: invitedUsers);
      }

      events.add((event, room.id, canEdit, hasAccepted));
    }

    return events;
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

  /// Creates a new murmr event room and auto-generates a pixel-art cover image.
  ///
  /// [event] — the event data to persist as Matrix room state.
  ///
  /// After creating the room the method generates a seeded pixel mosaic using
  /// the current timestamp and uploads it as the room avatar so all members
  /// (and the home feed thumbnail) see the same image immediately.
  ///
  /// Side effects: resets [eventDraftProvider], invalidates [murmrEventsProvider],
  /// and navigates the creation drawer back to the input-details page.
  ///
  /// Throws [MatrixException] if the server rejects room creation or the
  /// avatar upload.
  Future<void> sendEvent(MurmrEvent event) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    final invitees = profileToIds(event.invitedUsers);

    final roomId = await matrix.client.createRoom(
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

    // Generate and upload a pixel-art cover immediately so the image is
    // available to all members without a separate step.
    await _generateAndUploadCover(matrix.client, roomId);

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

  /// Generates a new pixel-art cover image for an existing event and uploads
  /// it as the room avatar, replacing any previous image.
  ///
  /// [roomId] — the Matrix room ID of the event.
  ///
  /// Uses the current timestamp as seed so each call produces a distinct image.
  ///
  /// Side effect: invalidates [roomAvatarProvider] for [roomId] so the UI
  /// refreshes immediately.
  ///
  /// Throws [MatrixException] if the upload or avatar state update fails.
  /// Throws [StateError] if the room is not found in the local cache.
  Future<void> regenerateEventImage(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    await _generateAndUploadCover(matrix.client, roomId);
    ref.invalidate(roomAvatarProvider(roomId));
  }

  /// Generates a pixel mosaic and uploads it as the room avatar.
  ///
  /// [client] — the active Matrix client.
  /// [roomId] — the target room.
  ///
  /// Uses [DateTime.now] as seed so repeated calls yield different images.
  Future<void> _generateAndUploadCover(Client client, String roomId) async {
    final room = client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    final bytes = await generatePixelMosaic(
      seed: DateTime.now().millisecondsSinceEpoch,
    );

    await room.setAvatar(MatrixFile(bytes: bytes, name: 'event_cover.png'));
  }

  /// Accept an event invite by joining the room.
  Future<void> acceptEvent(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    await room.join();
    ref.invalidate(murmrEventsProvider);
  }

  /// Decline an event invite by leaving and forgetting the room.
  Future<void> declineEvent(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Event room $roomId not found');

    await room.leave();
    await room.forget();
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
}
