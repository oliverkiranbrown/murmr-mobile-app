import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer_header.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The header of the details step: close on the left, and in create mode only,
/// a forward arrow that unlocks once a title and start date are set (#75).
class InputDetailsHeader extends ConsumerWidget {
  /// Matrix room ID of the event being edited, or null when creating.
  final String? editRoomId;

  /// Whether the draft has the title and start date needed to move on.
  final bool isReadyToInvite;

  /// Creates an [InputDetailsHeader].
  ///
  /// [editRoomId] — null when creating a new event.
  /// [isReadyToInvite] — whether the forward arrow is enabled.
  const InputDetailsHeader({
    super.key,
    required this.editRoomId,
    required this.isReadyToInvite,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EventDrawerHeader(
      title: editRoomId != null ? 'Edit Event' : 'Create Event',
      leading: IconButton(
        icon: const Icon(Icons.close, color: Color(0xFF18191B)),
        onPressed: () => shadcn.closeDrawer(context),
      ),
      trailing: editRoomId == null
          ? IconButton(
              tooltip: 'Invite friends',
              icon: Icon(
                Icons.chevron_right,
                color: isReadyToInvite
                    ? const Color(0xFF18191B)
                    : const Color(0xFFBFC2C8),
              ),
              // Title + start date are required before the flow can move on to
              // inviting people (issue #75).
              onPressed: isReadyToInvite
                  ? () => ref
                        .read(eventCreationPageProvider.notifier)
                        .goTo(EventDrawerPage.inviteUsers)
                  : null,
            )
          : null,
    );
  }
}
