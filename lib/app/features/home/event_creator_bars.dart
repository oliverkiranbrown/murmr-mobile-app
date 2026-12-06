import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/event_share.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Bottom bar shown to the event creator in view mode.
///
/// The LHS pencil button enters inline edit mode. The RHS share button opens
/// the event share sheet, pre-filled with this event's shareable link.
///
/// [roomId] — Matrix room ID used to generate the event share URL.
/// [eventTitle] — event title used to personalise the share message.
/// [event] — full event data forwarded to the share sheet so the "Add to
///   calendar" option can populate native calendar fields.
/// [onEdit] — callback to enter edit mode.
class CreatorBottomBar extends ConsumerWidget {
  const CreatorBottomBar({
    super.key,
    required this.roomId,
    required this.eventTitle,
    required this.event,
    required this.onEdit,
  });

  final String roomId;
  final String eventTitle;
  final MurmrEvent event;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: onEdit,
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Icon(shadcn.BootstrapIcons.pencil, size: 16)],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: () async {
                  // Never construct or show the share URL while the public
                  // link is off — see eventPublicLinkStateEventType.
                  if (!event.isPubliclyShared) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Turn on "Public link" above to share this event.',
                        ),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    return;
                  }

                  final url = eventShareUrl(roomId);

                  if (!context.mounted) return;
                  await showShareSheet(
                    context,
                    url: url,
                    message: eventShareMessage(url, eventTitle),
                    title: 'Share event',
                    displayUrl: eventShareDisplayUrl(roomId),
                  );
                },
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Icon(shadcn.BootstrapIcons.share, size: 16)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom bar shown to the creator while in edit mode.
///
/// "Update" persists metadata via [murmrEventActionsProvider.updateEvent] and
/// invites any newly selected users via [murmrEventActionsProvider.inviteUsersToEvent],
/// then pops the route.
///
/// "Cancel" discards changes and returns to view mode via [onCancel].
///
/// [roomId] — Matrix room ID of the event to update.
/// [originalEvent] — Event data before editing, used to diff new invitees.
/// [onCancel] — Exits edit mode without saving.
class EditBottomBar extends ConsumerWidget {
  const EditBottomBar({
    super.key,
    required this.roomId,
    required this.originalEvent,
    required this.onCancel,
  });

  final String roomId;
  final MurmrEvent originalEvent;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);
    final actions = ref.read(murmrEventActionsProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: onCancel,
                child: const Center(child: Text('Cancel')).h4,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: () {
                  // Update event metadata.
                  actions.updateEvent(roomId, draft);

                  // Invite only users who weren't already in the room.
                  final originalIds = originalEvent.invitedUsers
                      .map((u) => u.userId)
                      .whereType<String>()
                      .toSet();
                  final newInvitees = draft.invitedUsers
                      .where((u) => !originalIds.contains(u.userId))
                      .toList();
                  if (newInvitees.isNotEmpty) {
                    actions.inviteUsersToEvent(roomId, newInvitees);
                  }

                  // Return to view mode rather than closing the screen.
                  onCancel();
                },
                child: const Center(child: Text('Update')).h4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
