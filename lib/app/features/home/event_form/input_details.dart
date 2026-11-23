import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/date_time_summary_row.dart';
import 'package:murmr_mobile_app/app/features/home/link_summary_row.dart';
import 'package:murmr_mobile_app/app/features/home/location_summary_row.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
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
    // Own controller for the "Public link" switch, seeded once from the
    // draft. Drives the switch directly so it flips the instant it's
    // tapped, instead of waiting on the eventDraftProvider rebuild that
    // every other field on this screen also triggers — the notifier call in
    // onChanged still keeps the draft in sync for sendEvent to read later.
    final publicLinkEnabled = useState(draftEvent.isPubliclyShared);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Container(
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
              icon: const Icon(Icons.close, color: Color(0xFF18191B)),
              onPressed: () => shadcn.closeDrawer(context),
            ),
            trailing: editRoomId == null
                ? IconButton(
                    icon: const Icon(
                      Icons.chevron_right,
                      color: Color(0xFF18191B),
                    ),
                    onPressed: () => ref
                        .read(eventCreationPageProvider.notifier)
                        .goTo(EventDrawerPage.inviteUsers),
                  )
                : null,
          ),

          // ── Title ───────────────────────────────────────────────────
          // Intentionally uses a raw Flutter TextField (not shadcn.TextField)
          // to achieve the large centred title styling that shadcn lacks.
          TextField(
            controller: titleController,
            onChanged: (value) =>
                ref.read(eventDraftProvider.notifier).setTitle(value),
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            style: const TextStyle(
              color: Color(0xFF18191B),
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
            decoration: InputDecoration(
              hintText: 'Title...',
              hintStyle: const TextStyle(
                color: Color(0xFFBFC2C8),
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFFBDA9D), width: 2),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFE48A1B), width: 2),
              ),
              border: InputBorder.none,
            ),
          ),
          const SizedBox(height: 16),

          // ── Date & time ─────────────────────────────────────────────
          const DateTimeSummaryRow(),
          const SizedBox(height: 12),

          // ── Location ────────────────────────────────────────────────
          const LocationSummaryRow(),
          const SizedBox(height: 12),

          // ── Link ─────────────────────────────────────────────────────
          const LinkSummaryRow(),
          const SizedBox(height: 12),

          // ── Description ──────────────────────────────────────────────
          shadcn.TextArea(
            textAlignVertical: TextAlignVertical.top,
            placeholder: const Text(
              'Add description (optional)',
              style: TextStyle(color: Color(0xFF797D86)),
            ),
            expandableHeight: true,
            initialHeight: 80,
            onChanged: (value) =>
                ref.read(eventDraftProvider.notifier).setDescription(value),
            controller: descriptionController,
          ),
          const SizedBox(height: 12),

          // ── RSVP visibility ──────────────────────────────────────────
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
                value: draftEvent.rsvpVisibility,
                onChanged: (value) => ref
                    .read(eventDraftProvider.notifier)
                    .setRsvpVisibility(value),
              ),
            ],
          ),

          // ── Public link ────────────────────────────────────────────────
          // Create-only: once the event exists, this is changed via the
          // standalone immediate-effect toggle on the event's own screen
          // instead (see _PublicLinkToggle in event_screen.dart), not here.
          if (editRoomId == null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Public link',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Anyone with the link can see the title, time, '
                        'location, and RSVP count — not the guest list',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF797D86),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                shadcn.Switch(
                  value: publicLinkEnabled.value,
                  onChanged: (value) {
                    publicLinkEnabled.value = value;
                    ref
                        .read(eventDraftProvider.notifier)
                        .setPublicLinkEnabled(value);
                  },
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          Spacer(),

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
                    variance: shadcn.ButtonVariance.primary,
                    size: shadcn.ButtonSize.large,
                  ),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.inviteUsers),
                  child: const Center(child: Text('Invite')).h4,
                ),
              ),
            ),
        ],
      ),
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
/// optional [trailing] icon on the right.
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
                  color: Color(0xFF18191B),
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
