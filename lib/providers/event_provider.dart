


import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

final eventDraftProvider = 
  NotifierProvider.autoDispose<EventDraftNotifier, MurmrEvent>(
    EventDraftNotifier.new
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

  void setLocation(String value) {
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
    state = state.copyWith(
      hasEndTime: !state.hasEndTime,
    );
  }

  // -----------------------
  // Invited users
  // -----------------------

  /// Toggle invite status for a user
  void toggleInvite(Profile profile) {

    final exists = state.invitedUsers
        .any((p) => p.userId == profile.userId);

    if (exists) {

      final updated = state.invitedUsers
          .where((p) => p.userId != profile.userId)
          .toList();

      state = state.copyWith(invitedUsers: updated);

    } else {

      final updated = [
        ...state.invitedUsers,
        profile,
      ];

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

final murmrEventsProvider =
    AsyncNotifierProvider.autoDispose<MurmrEventsNotifier, List<(MurmrEvent, String, bool)>>(
  MurmrEventsNotifier.new,
);

class MurmrEventsNotifier extends AsyncNotifier<List<(MurmrEvent, String, bool)>> {

  @override
  Future<List<(MurmrEvent, String, bool)>> build() async {
    return await _grabEvents();
  }

  Future<List<(MurmrEvent, String, bool)>> _grabEvents() async {

    //ref.watch(matrixRoomStateProvider);  // Watch room state changes, not sync
    ref.watch(matrixSyncProvider); // Watch sync to get real-time updates
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <(MurmrEvent, String, bool)>[];

    final rooms =  matrix.client.rooms;

    for (final room in rooms) {

      final eventState = room.getState("m.room.create");

      final type = eventState?.content["type"];

      /// Filter out fluff
      if (type != "coop.murmr.event") continue;

      /// UI needs to flag whether user made this event or not
      final canEdit = eventState?.content["creator"] == matrix.client.userID;

      // Ensure all state events are loaded
      await room.postLoad(); 

      /// Grab room from stale (membership could be stale)
      final event = MurmrEvent.fromRoom(room);

      /// Handle case where user invited, not member
      if (!room.participantListComplete) {
        
        final invitedUsers = <Profile>[];
        for (final user in room.getParticipants()) {
          invitedUsers.add(
            Profile(
              userId: user.id,
              displayName: user.displayName,
              avatarUrl: user.avatarUrl
            ));
          event.copyWith(invitedUsers: invitedUsers);
        }
      } 

      /// Event object to list  with ability to edit if user is creator
      final triple = (event, room.id, canEdit);

      events.add(triple);
    }

    return events;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_grabEvents);
  }
}

/// Don't hold state, just send actions off
final murmrEventActionsProvider =
    Provider<MurmrEventActions>((ref) {
  return MurmrEventActions(ref);
});

class MurmrEventActions {

  MurmrEventActions(this.ref);
  final Ref ref;

  Future<void> sendEvent(MurmrEvent event) async {

    final matrix = await ref.watch(matrixServiceProvider.future);

    final invitees = profileToIds(event.invitedUsers);

    await matrix.client.createRoom(
      creationContent: {
        "type": "coop.murmr.event"
      },
      initialState: [
        StateEvent(
          type: "coop.murmr.event",
          content: event.toJson(),
          stateKey: "coop.murmr.event.type",
        )
      ],
      invite: invitees,
      name: event.title,
      topic: event.description,
    );

    /// --- Reset event form
    ref.read(eventDraftProvider.notifier).reset();

    /// refresh event list after sending
    ref.invalidate(murmrEventsProvider);

    ref.read(eventCreationPageProvider.notifier).goTo(EventDrawerPage.inputDetails);
  }

  Future<void> updateEvent(String roomId, MurmrEvent event) async {

    final matrix = await ref.watch(matrixServiceProvider.future);

    /// Send update to the server
    await matrix.client.setRoomStateWithKey(
      roomId, 
      "coop.murmr.event", 
      "coop.murmr.event.type", 
      event.toJson()
    );

    /// refresh event list after sending
    ref.invalidate(murmrEventsProvider);
  }
}
