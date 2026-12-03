import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/confirm_event.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_created_screen.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/input_details.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/invite_friends.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';

/// The multi-step drawer for creating a new event, or editing an existing one.
///
/// When [editRoomId] is `null` the drawer operates in **create** mode:
/// the full three-step flow (details → invite → confirm/send) is available.
///
/// When [editRoomId] is provided the drawer operates in **edit** mode:
/// `InputEventDetails` saves changes to the existing room, and `InviteFriends`
/// invites new members to it. The confirmation step is not shown.
///
/// The drawer background is always soft-peach-50 (#fef6e7).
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
    // Keep draft alive while the drawer is open; autoDispose still fires on close.
    ref.watch(eventDraftProvider);

    Widget pageWidget;
    switch (page) {
      case EventDrawerPage.inputDetails:
        pageWidget = InputEventDetails(editRoomId: editRoomId);
      case EventDrawerPage.inviteUsers:
        pageWidget = InviteFriends(editRoomId: editRoomId);
      case EventDrawerPage.confirmation:
        pageWidget = ConfirmEvent();
      case EventDrawerPage.eventCreated:
        pageWidget = const EventCreatedScreen();
    }

    return ColoredBox(
      color: const Color(0xFFFEF6E7), // soft-peach-50
      child: pageWidget,
    );
  }
}
