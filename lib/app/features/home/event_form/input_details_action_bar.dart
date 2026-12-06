import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/models/event_draft_readiness.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The bottom button of the details step, plus the reason it is disabled.
///
/// Editing saves the draft immediately; creating needs a title and a start
/// date before the invite step can begin (#75).
class InputDetailsActionBar extends ConsumerWidget {
  /// Matrix room ID of the event being edited, or null when creating.
  final String? editRoomId;

  /// The draft being edited, read for its readiness flag and saved on tap.
  final MurmrEvent event;

  /// Creates an [InputDetailsActionBar].
  ///
  /// [editRoomId] — null when creating a new event.
  /// [event] — the current draft.
  const InputDetailsActionBar({
    super.key,
    required this.editRoomId,
    required this.event,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            child: shadcn.Button(
              enabled: editRoomId != null || event.isReadyToInvite,
              style: const shadcn.ButtonStyle(
                variance: shadcn.ButtonVariance.primary,
                size: shadcn.ButtonSize.large,
              ),
              onPressed: editRoomId != null
                  ? () {
                      ref
                          .read(murmrEventActionsProvider)
                          .updateEvent(editRoomId!, event);
                      shadcn.closeDrawer(context);
                    }
                  : () => ref
                        .read(eventCreationPageProvider.notifier)
                        .goTo(EventDrawerPage.inviteUsers),
              child: Center(
                child: Text(editRoomId != null ? 'Update Event' : 'Invite'),
              ).h4,
            ),
          ),
        ),
        if (editRoomId == null && !event.isReadyToInvite)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Add a title and start date to invite people',
              style: TextStyle(color: Color(0xFF797D86), fontSize: 12),
            ),
          ),
      ],
    );
  }
}
