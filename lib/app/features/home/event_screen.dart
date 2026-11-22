
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_edit_bodies.dart';
import 'package:murmr_mobile_app/app/features/home/event_screen_header.dart';
import 'package:murmr_mobile_app/app/features/home/event_view_body.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_detail_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/ui/warning_popup.dart';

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
    // Grab the live event - rebuilds on matrix sync
    final liveEvent = ref.watch(eventDetailProvider(roomId));
    final displayEvent = liveEvent.value ?? event;

    return Scaffold(
      backgroundColor: const Color(0xFFFEF6E7), // soft-peach-50
      body: SafeArea(
        child: Column(
          children: [
            EventScreenHeader(
              isEditing: isEditing.value,
              canEdit: canEdit,
              hasAccepted: hasAccepted,
              onClose: isEditing.value
                  ? () => isEditing.value = false
                  : () => Navigator.pop(context),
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
                        ref.read(murmrEventActionsProvider).cancelEvent(roomId);
                      },
                    )
                  : null,
            ),
            const Divider(
              height: 1,
              color: Color(0xFFFBDA9D),
            ), // soft-peach-200

            Expanded(
              child: isEditing.value
                  ? EditBody(event: event)
                  : ViewBody(
                      event: displayEvent,
                      canEdit: canEdit,
                      roomId: roomId,
                    ),
            ),

            const Divider(height: 1, color: Color(0xFFFBDA9D)),

            if (canEdit)
              isEditing.value
                  ? EditBottomBar(
                      roomId: roomId,
                      originalEvent: event,
                      onCancel: () => isEditing.value = false,
                    )
                  : CreatorBottomBar(
                      roomId: roomId,
                      eventTitle: event.title,
                      event: displayEvent,
                      onEdit: () => isEditing.value = true,
                    )
            else
              InviteeBottomBar(roomId: roomId, hasAccepted: hasAccepted),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------


// ---------------------------------------------------------------------------
// View body
// ---------------------------------------------------------------------------




// ---------------------------------------------------------------------------
// Edit body
// ---------------------------------------------------------------------------


// ---------------------------------------------------------------------------
// Bottom action bars
// ---------------------------------------------------------------------------




// ---------------------------------------------------------------------------
// Small shared widgets
// ---------------------------------------------------------------------------

