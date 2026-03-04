

import 'package:flutter/src/widgets/framework.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/confirm_event.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/input_details.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/invite_friends.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';

class EventCreationDrawer extends ConsumerWidget {
  const EventCreationDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    
    final page = ref.watch(eventCreationPageProvider);

    switch (page) {
      /// --- Let user input details
      case EventDrawerPage.inputDetails:
        return InputEventDetails();
      /// --- Now invite friends
      case EventDrawerPage.inviteUsers:
        return InviteFriends();
      /// --- Send off to mates!
      case EventDrawerPage.confirmation:
        return ConfirmEvent();
    }
  }
}