import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/contact_providers.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/date_time_summary_row.dart';
import 'package:hudl_mobile_app/ui/components/event_background.dart';
import 'package:hudl_mobile_app/ui/components/location_summary_row.dart';
import 'package:hudl_mobile_app/ui/components/friend_picker_list.dart';
import 'package:hudl_mobile_app/ui/components/static_map_tile.dart';
import 'package:hudl_mobile_app/ui/components/warning_popup.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/maps_launcher.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Full-screen event detail page.
///
/// Wraps its content in a [ProviderScope] that pre-fills [eventDraftProvider]
/// with the current event, so the inline edit form is ready without any
/// extra setup at the call site.
///
/// The inner [_EventScreenBody] manages a local `isEditing` flag:
/// - **View mode**: read-only details over the blurred background.
/// - **Edit mode**: a near-opaque frosted pane with all fields editable inline.
///
/// [roomId] — Matrix room ID for this event.
/// [event] — Current event data shown on entry.
/// [canEdit] — `true` when the current user is the event creator.
/// [hasAccepted] — `true` when the current user has already joined the room.
class EventScreen extends StatelessWidget {
  /// Creates an [EventScreen].
  ///
  /// [roomId] — Matrix room ID of the event.
  /// [event] — Current event data.
  /// [canEdit] — Whether the current user is the creator.
  /// [hasAccepted] — Whether the current user has already joined.
  const EventScreen({
    super.key,
    required this.roomId,
    required this.event,
    required this.canEdit,
    required this.hasAccepted,
  });

  final String roomId;
  final MurmrEvent event;
  final bool canEdit;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context) {
    // Pre-fill the draft so it is ready when the user enters edit mode.
    return ProviderScope(
      overrides: [
        eventDraftProvider.overrideWith(() {
          final notifier = EventDraftNotifier();
          notifier.setInitialEvent(event);
          return notifier;
        }),
      ],
      child: _EventScreenBody(
        roomId: roomId,
        event: event,
        canEdit: canEdit,
        hasAccepted: hasAccepted,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Body — manages edit/view toggle
// ---------------------------------------------------------------------------

/// Inner widget that owns the [isEditing] flag and lays out the screen.
class _EventScreenBody extends HookConsumerWidget {
  const _EventScreenBody({
    required this.roomId,
    required this.event,
    required this.canEdit,
    required this.hasAccepted,
  });

  final String roomId;
  final MurmrEvent event;
  final bool canEdit;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEditing = useState(false);
    final isRegenerating = useState(false);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          EventBackground(roomId: roomId),

          // Blur and darken so content is legible.
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),

          SafeArea(
            child: Column(
              children: [
                _EventScreenHeader(
                  isEditing: isEditing.value,
                  canEdit: canEdit,
                  hasAccepted: hasAccepted,
                  isRegenerating: isRegenerating.value,
                  onRegenerate: canEdit && !isEditing.value
                      ? () async {
                          isRegenerating.value = true;
                          try {
                            await ref
                                .read(murmrEventActionsProvider)
                                .regenerateEventImage(roomId);
                          } finally {
                            isRegenerating.value = false;
                          }
                        }
                      : null,
                  onDelete: canEdit && !isEditing.value
                      ? () => showConfirmDialog(
                          context: context,
                          title: 'Cancel Event',
                          description:
                              'Are you sure you want to cancel this event? All invitees will be removed.',
                          confirmLabel: 'Yes, cancel event',
                          cancelLabel: 'No, keep it',
                          onConfirm: () {
                            Navigator.pop(context);
                            ref
                                .read(murmrEventActionsProvider)
                                .cancelEvent(roomId);
                          },
                        )
                      : null,
                ),
                const Divider(height: 1, color: Colors.white24),

                Expanded(
                  child: isEditing.value
                      ? _EditBody(event: event)
                      : _ViewBody(event: event),
                ),

                const Divider(height: 1, color: Colors.white24),

                if (canEdit)
                  isEditing.value
                      ? _EditBottomBar(
                          roomId: roomId,
                          originalEvent: event,
                          onCancel: () => isEditing.value = false,
                        )
                      : _CreatorBottomBar(onEdit: () => isEditing.value = true)
                else
                  _InviteeBottomBar(roomId: roomId, hasAccepted: hasAccepted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Placeholder background
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

/// Top bar: optional delete bin (creator, view mode only) • centred title • X close.
///
/// The X always closes the screen. In edit mode the bin is hidden — cancelling
/// edits is done via the bottom bar's "Cancel" button.
///
/// [isEditing] — hides the bin when `true`.
/// [canEdit] — whether the current user is the creator.
/// [hasAccepted] — used to pick the view-mode title text.
/// [onDelete] — fires after user confirms deletion; `null` hides the bin.
class _EventScreenHeader extends StatelessWidget {
  const _EventScreenHeader({
    required this.isEditing,
    required this.canEdit,
    required this.hasAccepted,
    required this.isRegenerating,
    this.onRegenerate,
    this.onDelete,
  });

  final bool isEditing;
  final bool canEdit;
  final bool hasAccepted;
  final bool isRegenerating;
  final VoidCallback? onRegenerate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final title = isEditing
        ? 'Editing Event'
        : canEdit
        ? 'Your Event'
        : hasAccepted
        ? 'Event Details'
        : "You're Invited";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          if (canEdit && !isEditing)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: isRegenerating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.shuffle, color: Colors.white),
                  tooltip: 'New image',
                  onPressed: isRegenerating ? null : onRegenerate,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.white),
                  onPressed: onDelete,
                ),
              ],
            )
          else
            const SizedBox(width: 40),

          Expanded(
            child: Center(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// View body
// ---------------------------------------------------------------------------

/// Read-only event details rendered over the blurred background.
class _ViewBody extends StatelessWidget {
  const _ViewBody({required this.event});

  final MurmrEvent event;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title + description ────────────────────────────────────
          Center(
            child: Text(
              event.title.isEmpty ? 'Untitled Event' : event.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          if (event.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                event.description,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.75)),
                textAlign: TextAlign.center,
              ),
            ),
          ],

          const SizedBox(height: 28),

          // ── When ───────────────────────────────────────────────────
          const _SectionHeading('When'),
          const SizedBox(height: 8),
          _FrostedCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailRow(
                  icon: Icons.play_arrow,
                  label: 'Start',
                  value: formatDateTime(event.startDate, event.startTime),
                ),
                if (event.hasEndTime) ...[
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Icons.stop,
                    label: 'End',
                    value: formatDateTime(event.endDate, event.endTime),
                  ),
                ],
              ],
            ),
          ),

          // ── Where ──────────────────────────────────────────────────
          if (event.location != null) ...[
            const SizedBox(height: 20),
            const _SectionHeading('Where?'),
            const SizedBox(height: 8),
            _FrostedCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.location!.displayName.split(',').first.trim(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.location!.displayName,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => launchMapsForLocation(event.location!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: StaticMapTile(
                        lat: event.location!.lat,
                        lng: event.location!.lng,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ── Who ────────────────────────────────────────────────────
          const SizedBox(height: 20),
          const _SectionHeading('Who?'),
          const SizedBox(height: 8),
          _FrostedCard(
            child: event.invitedUsers.isEmpty
                ? Text(
                    'No one else invited yet',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  )
                : Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final user in event.invitedUsers)
                        _InviteePill(name: user.displayName ?? user.userId),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Edit body
// ---------------------------------------------------------------------------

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
class _EditBody extends HookConsumerWidget {
  const _EditBody({required this.event});

  final MurmrEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);
    final notifier = ref.read(eventDraftProvider.notifier);

    final titleController = useTextEditingController(text: event.title);
    final descController = useTextEditingController(text: event.description);

    final asyncContacts = ref.watch(contactsProvider);
    final invitedIds = draft.invitedUsers.map((u) => u.userId).toSet();

    // The parent Stack's BackdropFilter already blurs the EventBackground
    // across the whole screen, so the edit form sits directly on that blurred
    // image — no additional opaque layer needed.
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
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom action bars
// ---------------------------------------------------------------------------

/// Bottom bar shown to the event creator in view mode.
///
/// Both "Edit Event" and "Add Invitees" enter the same inline edit mode which
/// exposes all fields (details and invitees) in a single scrollable form.
///
/// [onEdit] — callback to enter edit mode.
class _CreatorBottomBar extends StatelessWidget {
  const _CreatorBottomBar({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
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
                onPressed: onEdit,
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Icon(shadcn.BootstrapIcons.personAdd, size: 16)],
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
class _EditBottomBar extends ConsumerWidget {
  const _EditBottomBar({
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
                      .toSet();
                  final newInvitees = draft.invitedUsers
                      .where((u) => !originalIds.contains(u.userId))
                      .toList();
                  if (newInvitees.isNotEmpty) {
                    actions.inviteUsersToEvent(roomId, newInvitees);
                  }

                  Navigator.pop(context);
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
class _InviteeBottomBar extends ConsumerWidget {
  const _InviteeBottomBar({required this.roomId, required this.hasAccepted});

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
                  ),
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

// ---------------------------------------------------------------------------
// Small shared widgets
// ---------------------------------------------------------------------------

/// A small uppercase section heading rendered in muted white.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.55),
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
      ),
    );
  }
}

/// Frosted-glass card used to group related event details in view mode.
class _FrostedCard extends StatelessWidget {
  const _FrostedCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          padding: const EdgeInsets.all(20),
          child: child,
        ),
      ),
    );
  }
}

/// A single labelled row in the details card (icon + bold label + value).
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.white.withValues(alpha: 0.8)),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ),
      ],
    );
  }
}

/// A pill-shaped chip showing a single invitee's display name in view mode.
class _InviteePill extends StatelessWidget {
  const _InviteePill({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Text(
        name,
        style: const TextStyle(color: Colors.white, fontSize: 13),
      ),
    );
  }
}
