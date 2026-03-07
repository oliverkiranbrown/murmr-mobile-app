import 'package:hooks_riverpod/hooks_riverpod.dart';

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