import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/date_time_summary_row.dart';
import 'package:murmr_mobile_app/app/features/home/location_summary_row.dart';
import 'package:murmr_mobile_app/shared/event_share.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/ui/friend_picker_list.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Inline edit form: title, description, date/time, location, and invitees.
///
/// Sits on a near-opaque white frosted pane so shadcn form components (which
/// expect a light background) render correctly. Reads from and writes to
/// [eventDraftProvider]. Text controllers are seeded once from [event] so the
/// fields show the current values; [onChanged] keeps the draft provider in sync.
///
/// The invitees section shows a bounded-height [FriendPickerList] so it can
/// render inside the outer [SingleChildScrollView].
///
/// [event] — original event, used to seed the text controllers once.
class EditBody extends HookConsumerWidget {
  const EditBody({super.key, required this.event});

  final MurmrEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);
    final notifier = ref.read(eventDraftProvider.notifier);

    final titleController = useTextEditingController(text: event.title);
    final descController = useTextEditingController(text: event.description);

    final asyncContacts = ref.watch(contactsProvider);
    final invitedIds = draft.invitedUsers
        .map((u) => u.userId)
        .whereType<String>()
        .toSet();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title ──────────────────────────────────────────────────
          shadcn.TextField(
            placeholder: const Text('Event title'),
            controller: titleController,
            onChanged: notifier.setTitle,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),

          const SizedBox(height: 12),

          // ── Description ────────────────────────────────────────────
          shadcn.TextArea(
            controller: descController,
            expandableHeight: true,
            initialHeight: 80,
            placeholder: const Text('Add description (optional)'),
            onChanged: notifier.setDescription,
          ),

          const SizedBox(height: 16),

          // ── Date / time ────────────────────────────────────────────
          const DateTimeSummaryRow(),

          const SizedBox(height: 12),

          // ── Location ───────────────────────────────────────────────
          const LocationSummaryRow(),

          const SizedBox(height: 24),

          // ── Invitees ───────────────────────────────────────────────
          const Text(
            'Invitees',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          // FriendPickerList uses ListView internally so it needs a
          // bounded height when placed inside SingleChildScrollView.
          SizedBox(
            height: 280,
            child: asyncContacts.when(
              data: (contacts) => FriendPickerList(
                contacts: contacts,
                selectedIds: invitedIds,
                onToggle: notifier.toggleInvite,
              ),
              error: (e, _) =>
                  Center(child: Text('Could not load contacts: $e')),
              loading: () => const Center(child: CircularProgressIndicator()),
            ),
          ),

          const SizedBox(height: 16),

          // ── RSVP visibility ────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Show RSVP breakdown to attendees',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Attendees can see who accepted, declined, or is pending',
                      style: TextStyle(fontSize: 12, color: Color(0xFF797D86)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              shadcn.Switch(
                value: draft.rsvpVisibility,
                onChanged: notifier.setRsvpVisibility,
              ),
            ],
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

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
  const CreatorBottomBar({super.key, 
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
  const EditBottomBar({super.key, 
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

/// Bottom bar shown to invitees: Accept/Decline when pending, Withdraw when
/// already accepted.
///
/// [roomId] — Matrix room ID of the event.
/// [hasAccepted] — Whether the current user has already joined.
class InviteeBottomBar extends ConsumerWidget {
  const InviteeBottomBar({super.key, required this.roomId, required this.hasAccepted});

  final String roomId;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(murmrEventActionsProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: hasAccepted
            ? SizedBox(
                width: double.infinity,
                child: shadcn.Button(
                  style: const shadcn.ButtonStyle(
                    variance: shadcn.ButtonVariance.secondary,
                    size: shadcn.ButtonSize.large,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    actions.declineEvent(roomId);
                  },
                  child: Text(
                    'Withdraw RSVP',
                    style: TextStyle(color: Colors.red.shade700),
                  ).center().h4,
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: shadcn.IconButton(
                      variance: shadcn.ButtonVariance.destructive,
                      icon: const Icon(Icons.cancel),
                      onPressed: () {
                        Navigator.pop(context);
                        actions.declineEvent(roomId);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: shadcn.IconButton(
                      variance: shadcn.ButtonVariance.primary,
                      icon: const Icon(shadcn.BootstrapIcons.check),
                      onPressed: () {
                        Navigator.pop(context);
                        actions.acceptEvent(roomId);
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
