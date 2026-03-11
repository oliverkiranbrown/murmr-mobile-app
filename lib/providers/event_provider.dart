


import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/friendship_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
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

    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <MurmrEvent>[];

    for (final room in matrix.client.rooms) {

      /// --- Ignore friendship flags --- 
      ///
      /// When a user accepts a friendship invite via [join], then 
      /// the directChat flag should be set. So to find non-friendships
      /// then we can exclude these rooms. 
      /// 
      /// Note, this would also include friendship invites at the moment
      /// so we'll need some room metadata to disaggriate those rooms. 
      if (room.isDirectChat) continue;

      final members = room.getParticipants();
      for (final m in members) {
        final relationship = await ref.watch(relationshipProvider(m.id).future);
        if (relationship != FriendshipStatus.friends) {
          /// Exit this loop, move to next room
         }
      }

      final eventState = room.getState("m.room.create");

      final type = eventState?.content["type"];

      print("Type of ${room.id} is $type");

      /// Filter out fluff
      if (type != "coop.murmr.event") continue;

      print("Room: ${room.id}, title: ${room.name}, type: $type");

      /// See the JSON we've attatched
      final state = room.getState("coop.murmr.event");

      print("This is the room ${room.id}'s title (from JSON): ${state?.content["title"]}");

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
      invite: invitees,
      name: event.title,
      topic: event.description,
    );

    ref.read(matrixRoomStateProvider.future);

    final room = matrix.client.getRoomById(roomId);

    if (room == null) return;

    /// TODO: I don't think this correctly inserts
    /// JSON into the room state. Can't seem to read
    /// from the client side. 
    room.setState(StrippedStateEvent(
      type: "coop.murmr.event", 
      content: event.toJson(), 
      senderId: matrix.client.userID!)
    );

    final state = room.getState(
      "coop.murmr.event"
    );

    print("The state of room ${room.id} is ${state?.content["description"]}");

    /// refresh event list after sending
    ref.invalidate(murmrEventsProvider);
  }
}
