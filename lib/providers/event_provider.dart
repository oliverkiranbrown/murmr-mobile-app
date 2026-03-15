


import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/friendship_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

final eventDraftProvider = 
  NotifierProvider<EventDraftNotifier, MurmrEvent>(
    EventDraftNotifier.new
  );

class EventDraftNotifier extends Notifier<MurmrEvent> {

  @override
  MurmrEvent build() {
    return const MurmrEvent();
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
    AsyncNotifierProvider.autoDispose<MurmrEventsNotifier, List<MurmrEvent>>(
  MurmrEventsNotifier.new,
);

class MurmrEventsNotifier extends AsyncNotifier<List<MurmrEvent>> {

  @override
  Future<List<MurmrEvent>> build() async {
    return await _grabEvents();
  }

  Future<List<MurmrEvent>> _grabEvents() async {

    ref.watch(matrixRoomStateProvider);  // Watch room state changes, not sync
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <MurmrEvent>[];

    final rooms =  matrix.client.rooms;

    for (final room in rooms) {

      final eventState = room.getState("m.room.create");

      final type = eventState?.content["type"];
      final canEdit = eventState?.content["creator"] == matrix.client.userID;

      /// Filter out fluff
      if (type != "coop.murmr.event") continue;

      /// See the JSON we've attatched
      /// This is null after a logout. Why?
      final state = room.getState("coop.murmr.event", "coop.murmr.event.type");

      print("The user can edit this event: $canEdit");

      print("The description of room ${room.id} is ${state?.content["description"]}");  
      print("The location of room ${room.id} is ${state?.content["location"]}");  
      print("The description of room ${room.id} is ${state?.content["description"]}");  
      print("The start date of room ${room.id} is ${state?.content["startDate"]}");
      print("The start time of room ${room.id} is ${state?.content["startTime"]}");
      print("The end date of room ${room.id} is ${state?.content["endDate"]}");
      print("The end time of room ${room.id} is ${state?.content["endTime"]}");

      /// Event object to list
      //final pair = List<MurmrEvent.fromRoom(room), canEdit>
      

      events.add(MurmrEvent.fromRoom(room));
    }

    for (final event in events) {
      print(event.toString());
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

    final roomId = await matrix.client.createRoom(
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

    ref.read(matrixRoomStateProvider.future);

    final room = matrix.client.getRoomById(roomId);

    if (room == null) return;

    /// Send the state event to the server
    room.setState(StrippedStateEvent(
      type: "coop.murmr.event", 
      content: event.toJson(), 
      senderId: matrix.client.userID!,
      stateKey: "coop.murmr.event.type",
    ));

    /// --- Reset event form
    ref.read(eventDraftProvider.notifier).reset();

    /// refresh event list after sending
    ref.invalidate(murmrEventsProvider);
  }
}
