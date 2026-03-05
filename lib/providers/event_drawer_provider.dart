

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:matrix/matrix.dart';

enum EventDrawerPage {
  inputDetails,
  inviteUsers,
  confirmation,
}

/// --- Control which page of the event form the user is on
final eventCreationPageProvider =
  NotifierProvider<EventCreationPageNotifier, EventDrawerPage>(
    EventCreationPageNotifier.new
  );

class EventCreationPageNotifier extends Notifier<EventDrawerPage> {
  @override
  EventDrawerPage build() {
    return EventDrawerPage.inputDetails;
  }

  void goTo(EventDrawerPage page) {
    state = page;
  }
}

/// --- Track who the user has invited to an event
final invitedUsersProvider = 
  NotifierProvider<InvitedUsersNotifier, List<Profile>>(
    InvitedUsersNotifier.new
  );
class InvitedUsersNotifier extends Notifier<List<Profile>> {
  @override
  List<Profile> build() {
    return [];
  }

  /// toggle invite for user
  void toggle(Profile profile) {
    final exists = state.any((p) => p.userId == profile.userId);

    if (exists) {
      /// Remove the user from the list
      state = state.where((p) => p.userId != profile.userId).toList();
    } else {
      state = [...state, profile];
    }
  }

  /// clear list when event cancelled
  void clear() {
    state = [];
  }
}