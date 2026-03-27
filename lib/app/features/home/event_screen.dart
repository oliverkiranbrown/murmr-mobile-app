import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/static_map_tile.dart';
import 'package:hudl_mobile_app/ui/components/warning_popup.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/maps_launcher.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Full-screen event detail page shown when a user taps an event card.
///
/// Renders a blurred gradient background (placeholder until real event images
/// are implemented) with the event's details layered on top. The bottom
/// action bar adapts based on the viewer's role:
///
/// - **Creator** (`canEdit == true`): "Edit Event" and "Add Invitees" buttons
///   that open the corresponding step of the creation drawer in edit mode.
/// - **Invitee (pending)**: Accept / Decline icon buttons.
/// - **Invitee (accepted)**: "Withdraw RSVP" button.
///
/// [roomId] — Matrix room ID for this event.
/// [event]  — The event data to display.
/// [canEdit] — `true` when the current user is the event creator.
/// [hasAccepted] — `true` when the current user has joined the room.
class EventScreen extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Placeholder background — will be replaced by the event's image.
          const _PlaceholderBackground(),

          // Blur the placeholder and darken it so content is legible.
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),

          SafeArea(
            child: Column(
              children: [
                _EventScreenHeader(
                  canEdit: canEdit,
                  hasAccepted: hasAccepted,
                  onDelete: canEdit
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
                Expanded(child: _EventDetails(event: event)),
                const Divider(height: 1, color: Colors.white24),
                _BottomActionBar(
                  roomId: roomId,
                  event: event,
                  canEdit: canEdit,
                  hasAccepted: hasAccepted,
                ),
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

/// Warm gradient placeholder shown behind the blur until real event images
/// are wired up.
class _PlaceholderBackground extends StatelessWidget {
  const _PlaceholderBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6B35), Color(0xFFFF8C42), Color(0xFF2D1B69)],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

/// Top bar for the event screen with a centred title, optional delete bin
/// (creator only, left side), and a close X (right side).
///
/// [canEdit] — whether to show the delete bin.
/// [hasAccepted] — used to choose the title text for non-creator viewers.
/// [onDelete] — callback invoked after the user confirms deletion. Null when
///   the current user is not the creator.
class _EventScreenHeader extends StatelessWidget {
  const _EventScreenHeader({
    required this.canEdit,
    required this.hasAccepted,
    this.onDelete,
  });

  final bool canEdit;
  final bool hasAccepted;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final title = canEdit
        ? 'Your Event'
        : hasAccepted
        ? 'Event Details'
        : "You're Invited";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white),
              onPressed: onDelete,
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
// Event details (scrollable body)
// ---------------------------------------------------------------------------

/// Scrollable content area showing the event's title, description, and a
/// frosted-glass details card (times, location, map, invitees).
class _EventDetails extends StatelessWidget {
  const _EventDetails({required this.event});

  final MurmrEvent event;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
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

          const SizedBox(height: 24),

          // Frosted-glass details card
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                padding: const EdgeInsets.all(20),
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

                    if (event.location != null) ...[
                      const Divider(height: 24, color: Colors.white24),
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

                    const Divider(height: 24, color: Colors.white24),

                    // Invitees
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.group,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Invited (${event.invitedUsers.length})',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (event.invitedUsers.isEmpty)
                                Text(
                                  'No one else invited',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.6),
                                  ),
                                ),
                              if (event.invitedUsers.isNotEmpty)
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final user in event.invitedUsers)
                                      _InviteePill(
                                        name: user.displayName ?? user.userId,
                                      ),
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
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom action bar
// ---------------------------------------------------------------------------

/// Bottom bar whose contents differ by role:
///
/// - **Creator**: "Edit Event" and "Add Invitees" buttons that open the
///   creation drawer pre-filled with the existing event, starting at the
///   relevant step.
/// - **Invitee (pending)**: Decline (red X) and Accept (check) icon buttons.
/// - **Invitee (accepted)**: "Withdraw RSVP" button.
class _BottomActionBar extends ConsumerWidget {
  const _BottomActionBar({
    required this.roomId,
    required this.event,
    required this.canEdit,
    required this.hasAccepted,
  });

  final String roomId;
  final MurmrEvent event;
  final bool canEdit;
  final bool hasAccepted;

  /// Opens the event creation drawer in edit mode, starting at [startPage],
  /// with [eventDraftProvider] pre-filled from the existing event.
  void _openEditDrawer(
    BuildContext context,
    WidgetRef ref,
    EventDrawerPage startPage,
  ) {
    ref.read(eventCreationPageProvider.notifier).goTo(startPage);
    shadcn.openDrawer(
      context: context,
      builder: (context) {
        return ProviderScope(
          overrides: [
            eventDraftProvider.overrideWith(() {
              final notifier = EventDraftNotifier();
              notifier.setInitialEvent(event);
              return notifier;
            }),
          ],
          child: EventCreationDrawer(editRoomId: roomId),
        );
      },
      position: shadcn.OverlayPosition.bottom,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(murmrEventActionsProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: canEdit
            ? Row(
                children: [
                  Expanded(
                    child: shadcn.Button(
                      style: const shadcn.ButtonStyle(
                        variance: shadcn.ButtonVariance.secondary,
                        size: shadcn.ButtonSize.large,
                      ),
                      onPressed: () => _openEditDrawer(
                        context,
                        ref,
                        EventDrawerPage.inputDetails,
                      ),
                      child: const Center(child: Text('Edit Event')).h4,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: shadcn.Button(
                      style: const shadcn.ButtonStyle(
                        variance: shadcn.ButtonVariance.secondary,
                        size: shadcn.ButtonSize.large,
                      ),
                      onPressed: () => _openEditDrawer(
                        context,
                        ref,
                        EventDrawerPage.inviteUsers,
                      ),
                      child: const Center(child: Text('Add Invitees')).h4,
                    ),
                  ),
                ],
              )
            : hasAccepted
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

/// A pill-shaped chip showing a single invitee's display name.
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
