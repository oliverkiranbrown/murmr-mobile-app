


import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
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

