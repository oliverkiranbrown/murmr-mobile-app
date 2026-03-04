

import 'package:hooks_riverpod/hooks_riverpod.dart';

enum EventDrawerPage {
  inputDetails,
  inviteUsers,
  confirmation,
}

final eventCreationPageProvider =
  NotifierProvider<EventCreationPageNotifier, EventDrawerPage>(
    EventCreationPageNotifier.new
  );

class EventCreationPageNotifier extends Notifier<EventDrawerPage> {
  @override
  EventDrawerPage build() {
    // TODO: implement build
    return EventDrawerPage.inputDetails;
  }

  void goTo(EventDrawerPage page) {
    state = page;
  }
}