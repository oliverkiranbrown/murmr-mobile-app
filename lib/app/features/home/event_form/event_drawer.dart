import 'package:flutter/src/widgets/framework.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/confirm_event.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/input_details.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/invite_friends.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';

/// The multi-step drawer for creating a new event, or editing an existing one.
///
/// When [editRoomId] is `null` the drawer operates in **create** mode:
/// the full three-step flow (details → invite → confirm/send) is available.
///
/// When [editRoomId] is provided the drawer operates in **edit** mode:
/// `InputEventDetails` saves changes to the existing room, and `InviteFriends`
/// invites new members to it. The confirmation step is not shown.
///
/// [editRoomId] — Matrix room ID of the event being edited, or `null` for
///   a new event.
class EventCreationDrawer extends ConsumerWidget {
  /// Creates an [EventCreationDrawer].
  ///
  /// [editRoomId] — when non-null, the drawer edits the given event room
  ///   instead of creating a new one.
  const EventCreationDrawer({super.key, this.editRoomId});

  final String? editRoomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(eventCreationPageProvider);

    switch (page) {
      case EventDrawerPage.inputDetails:
        return InputEventDetails(editRoomId: editRoomId);
      case EventDrawerPage.inviteUsers:
        return InviteFriends(editRoomId: editRoomId);
      case EventDrawerPage.confirmation:
        // Confirmation step is only used in create mode.
        return ConfirmEvent();
    }
  }
}
