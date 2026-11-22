import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_date_picker.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_time_picker.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/maps_launcher.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/ui/date_time_row.dart';
import 'package:murmr_mobile_app/shared/ui/location_picker.dart';
import 'package:murmr_mobile_app/shared/ui/static_map_tile.dart';
import 'package:murmr_mobile_app/shared/ui/warning_popup.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The full-screen overlay card shown when a user taps an event.
///
/// Renders an edit view for the event creator (with a delete bin in the header)
/// or a read-only / RSVP view for invitees.
class MurmrOverlayEventCard extends ConsumerWidget {
  /// Creates a [MurmrOverlayEventCard].
  ///
  /// [event] — the event data to display or edit.
  /// [roomId] — the Matrix room ID for this event.
  /// [canEdit] — true if the current user is the event creator.
  /// [hasAccepted] — true if the current user has joined the room.
  const MurmrOverlayEventCard({
    super.key,
    required this.event,
    required this.roomId,
    required this.canEdit,
    required this.hasAccepted,
  });

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.sizeOf(context);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: size.width * 0.9,
          height: size.height * 0.9,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              _Header(
                canEdit: canEdit,
                hasAccepted: hasAccepted,
                onCancel: canEdit
                    ? () {
                        Navigator.pop(context);
                        ref.read(murmrEventActionsProvider).cancelEvent(roomId);
                      }
                    : null,
              ),
              const Divider(height: 1),
              Expanded(
                child: MurmrOverlayEventBody(
                  event: event,
                  roomId: roomId,
                  canEdit: canEdit,
                  hasAccepted: hasAccepted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({
    required this.canEdit,
    required this.hasAccepted,
    this.onCancel,
  });

  final bool canEdit;
  final bool hasAccepted;

  /// Called (after a confirm dialog) when the creator taps the delete bin.
  /// Null when the current user is not the event creator.
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final title = canEdit
        ? 'Edit Event'
        : hasAccepted
        ? 'Event Details'
        : "You're Invited";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          // Bin icon mirrors the position of the close button on the other side.
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => showConfirmDialog(
                context: context,
                title: 'Cancel Event',
                description:
                    'Are you sure you want to cancel this event? All invitees will be removed.',
                confirmLabel: 'Yes, cancel event',
                cancelLabel: 'No, keep it',
                onConfirm: onCancel ?? () {},
              ),
            )
          else
            const SizedBox(width: 40),
          Expanded(child: Center(child: Text(title).h3)),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Body router
// ---------------------------------------------------------------------------

class MurmrOverlayEventBody extends ConsumerWidget {
  const MurmrOverlayEventBody({
    super.key,
    required this.event,
    required this.roomId,
    required this.canEdit,
    required this.hasAccepted,
  });

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (canEdit) {
      return _EditBody(event: event, roomId: roomId);
    }
    return _ViewBody(event: event, roomId: roomId, hasAccepted: hasAccepted);
  }
}

// ---------------------------------------------------------------------------
// Edit body — creator
// ---------------------------------------------------------------------------

class _EditBody extends HookConsumerWidget {
  const _EditBody({required this.event, required this.roomId});

  final MurmrEvent event;
  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);

    // Initialised once with the original event values so the user sees
    // the current text, and onChanged keeps the draft provider in sync.
    final titleController = useTextEditingController(text: event.title);
    final descriptionController = useTextEditingController(
      text: event.description,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Title
          shadcn.TextField(
            placeholder: const Text('Event title'),
            controller: titleController,
            onChanged: (v) => ref.read(eventDraftProvider.notifier).setTitle(v),
          ),

          const SizedBox(height: 12),

          // --- Description
          shadcn.TextArea(
            controller: descriptionController,
            expandableHeight: true,
            initialHeight: 100,
            placeholder: const Text('Add description (optional)'),
            onChanged: (v) =>
                ref.read(eventDraftProvider.notifier).setDescription(v),
          ),

          const SizedBox(height: 16),

          // --- Date / time + location card
          shadcn.Card(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Start
                DateTimeRow(
                  label: 'Start',
                  datePicker: CompactDatePicker(
                    value: draft.startDate,
                    mode: shadcn.PromptMode.dialog,
                    stateBuilder: (date) => date.isBefore(DateTime.now())
                        ? shadcn.DateState.disabled
                        : shadcn.DateState.enabled,
                    onChanged: (v) =>
                        ref.read(eventDraftProvider.notifier).setStartDate(v!),
                    placeholder: const Text('Date'),
                    enabled: true,
                  ),
                  timePicker: CompactTimePicker(
                    value: draft.startTime,
                    mode: shadcn.PromptMode.dialog,
                    onChanged: (v) =>
                        ref.read(eventDraftProvider.notifier).setStartTime(v!),
                    placeholder: const Text('Time'),
                    enabled: true,
                  ),
                ),

                const SizedBox(height: 16),

                // End (animated expansion)
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  child: draft.hasEndTime
                      ? Column(
                          children: [
                            DateTimeRow(
                              label: 'End',
                              datePicker: CompactDatePicker(
                                value: draft.endDate,
                                mode: shadcn.PromptMode.dialog,
                                stateBuilder: (date) =>
                                    date.isBefore(DateTime.now())
                                    ? shadcn.DateState.disabled
                                    : shadcn.DateState.enabled,
                                onChanged: (v) => ref
                                    .read(eventDraftProvider.notifier)
                                    .setEndDate(v!),
                                placeholder: const Text('Date'),
                                enabled: true,
                              ),
                              timePicker: CompactTimePicker(
                                value: draft.endTime,
                                mode: shadcn.PromptMode.dialog,
                                onChanged: (v) => ref
                                    .read(eventDraftProvider.notifier)
                                    .setEndTime(v!),
                                placeholder: const Text('Time'),
                                enabled: true,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),

                // Toggle end time
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        draft.hasEndTime ? 'Remove end time' : 'Add end time',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Switch(
                      value: draft.hasEndTime,
                      onChanged: (_) =>
                          ref.read(eventDraftProvider.notifier).toggleEndTime(),
                    ),
                  ],
                ),

                const Divider(height: 28),

                // Location — always visible so the creator can add one
                LocationPicker(
                  value: draft.location,
                  onChanged: (loc) =>
                      ref.read(eventDraftProvider.notifier).setLocation(loc),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // --- Update button — only active when draft differs from original
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                  size: shadcn.ButtonSize.large,
                ),
                enabled: draft != event,
                onPressed: () {
                  ref
                      .read(murmrEventActionsProvider)
                      .updateEvent(roomId, draft);
                  Navigator.pop(context);
                },
                child: const Center(child: Text('Update Event')),
              ),
            ),
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// View body — invited user
// ---------------------------------------------------------------------------

class _ViewBody extends ConsumerWidget {
  const _ViewBody({
    required this.event,
    required this.roomId,
    required this.hasAccepted,
  });

  final MurmrEvent event;
  final String roomId;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(murmrEventActionsProvider);

    return Column(
      children: [
        // --- Scrollable event details
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Center(
                  child: Text(
                    event.title.isEmpty ? 'Untitled Event' : event.title,
                  ).h3,
                ),

                if (event.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Center(child: Text(event.description).muted),
                ],

                const SizedBox(height: 20),

                // Metadata card
                shadcn.Card(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Start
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

                      if (event.location != null) ...[
                        const Divider(height: 24),
                        _DetailRow(
                          icon: Icons.location_on,
                          label: 'Location',
                          value: event.location!.displayName,
                        ),
                        const SizedBox(height: 8),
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

                      const Divider(height: 24),

                      // Invitees
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.group, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Invited (${event.invitedUsers.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ).mono,
                                const SizedBox(height: 8),
                                if (event.invitedUsers.isEmpty)
                                  const Text('No one else invited').muted,
                                if (event.invitedUsers.isNotEmpty)
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final user in event.invitedUsers)
                                        _InviteePill(name: user.displayName),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),

        // --- Bottom action bar
        const Divider(height: 1),
        SafeArea(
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
                      ).h4.center(),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: shadcn.IconButton(
                          variance: shadcn.ButtonVariance.destructive,
                          icon: Icon(Icons.cancel),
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
                          icon: Icon(shadcn.BootstrapIcons.check),
                          onPressed: () {
                            Navigator.pop(context);
                            actions.acceptEvent(roomId);
                          },
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Small shared widgets
// ---------------------------------------------------------------------------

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
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Text('$label:', style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Expanded(child: Text(value).mono),
      ],
    );
  }
}

class _InviteePill extends StatelessWidget {
  const _InviteePill({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(name, style: const TextStyle(fontSize: 13)),
    );
  }
}
