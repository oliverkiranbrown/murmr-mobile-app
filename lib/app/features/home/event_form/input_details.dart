import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/date_time_summary_row.dart';
import 'package:hudl_mobile_app/ui/components/frosted_card.dart';
import 'package:hudl_mobile_app/ui/components/location_summary_row.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Step 1 of the event creation/edit flow: title, description, date/time,
/// and location.
///
/// In **create** mode ([editRoomId] is `null`) the bottom button navigates to
/// the invite step. In **edit** mode it calls [murmrEventActionsProvider]
/// `.updateEvent` on the existing room and closes the drawer.
///
/// [editRoomId] — Matrix room ID of the event being edited, or `null` for a
///   new event.
class InputEventDetails extends HookConsumerWidget {
  /// Creates an [InputEventDetails].
  ///
  /// [editRoomId] — when non-null, saving calls `updateEvent` instead of
  ///   navigating to the invite step.
  const InputEventDetails({super.key, this.editRoomId});

  final String? editRoomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftEvent = ref.watch(eventDraftProvider);
    final titleController = useTextEditingController(text: draftEvent.title);
    final descriptionController = useTextEditingController(
      text: draftEvent.description,
    );

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header ─────────────────────────────────────────────────
          _DrawerHeader(
            title: editRoomId != null ? 'Edit Event' : 'Create Event',
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => shadcn.closeDrawer(context),
            ),
            trailing: editRoomId == null
                ? IconButton(
                    icon: const Icon(Icons.chevron_right, color: Colors.white),
                    onPressed: () => ref
                        .read(eventCreationPageProvider.notifier)
                        .goTo(EventDrawerPage.inviteUsers),
                  )
                : null,
          ),

          // ── Title + description ─────────────────────────────────────
          FrostedCard(
            child: Column(
              children: [
                shadcn.TextField(
                  placeholder: const Text(
                    'Event title',
                    style: TextStyle(color: Colors.white54),
                  ),
                  onChanged: (value) =>
                      ref.read(eventDraftProvider.notifier).setTitle(value),
                  controller: titleController,
                ),
                const SizedBox(height: 8),
                shadcn.TextArea(
                  textAlignVertical: TextAlignVertical.top,
                  placeholder: const Text(
                    'Add description (optional)',
                    style: TextStyle(color: Colors.white54),
                  ),
                  expandableHeight: true,
                  initialHeight: 80,
                  onChanged: (value) => ref
                      .read(eventDraftProvider.notifier)
                      .setDescription(value),
                  controller: descriptionController,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Date & time ─────────────────────────────────────────────
          const DateTimeSummaryRow(),
          const SizedBox(height: 12),

          // ── Location ────────────────────────────────────────────────
          const LocationSummaryRow(),
          const SizedBox(height: 24),

          // ── Action button ───────────────────────────────────────────
          if (editRoomId != null)
            SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: shadcn.Button(
                  style: const shadcn.ButtonStyle(
                    variance: shadcn.ButtonVariance.primary,
                    size: shadcn.ButtonSize.large,
                  ),
                  onPressed: () {
                    ref
                        .read(murmrEventActionsProvider)
                        .updateEvent(editRoomId!, draftEvent);
                    shadcn.closeDrawer(context);
                  },
                  child: const Center(child: Text('Update Event')),
                ),
              ),
            )
          else
            SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: shadcn.Button(
                  style: const shadcn.ButtonStyle(
                    variance: shadcn.ButtonVariance.secondary,
                    size: shadcn.ButtonSize.large,
                  ),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.inviteUsers),
                  child: const Center(
                    child: Text(
                      'Invite Friends',
                      style: TextStyle(color: Colors.white),
                    ),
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
// Shared drawer header
// ---------------------------------------------------------------------------

/// A header row used across all event creation drawer steps.
///
/// Renders a close/back [leading] icon on the left, a centred [title], and an
/// optional [trailing] icon on the right. All text and icons are white to sit
/// correctly over the blurred pixel-art background.
///
/// [title] — the page title shown centred in the header.
/// [leading] — the leading icon button (e.g. close or back).
/// [trailing] — optional trailing icon button (e.g. forward arrow); when
///   `null` a blank placeholder keeps the title centred.
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.title,
    required this.leading,
    this.trailing,
  });

  final String title;
  final Widget leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          leading,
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
          trailing ??
              const SizedBox(width: 40), // keeps title centred when no trailing
        ],
      ),
    );
  }
}
