import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/date_time_summary_row.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_toggle_row.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/input_details_action_bar.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/input_details_header.dart';
import 'package:murmr_mobile_app/app/features/home/link_summary_row.dart';
import 'package:murmr_mobile_app/app/features/home/location_summary_row.dart';
import 'package:murmr_mobile_app/shared/models/event_draft_readiness.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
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
          InputDetailsHeader(
            editRoomId: editRoomId,
            isReadyToInvite: draftEvent.isReadyToInvite,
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
          EventToggleRow(
            title: 'Show RSVP breakdown to attendees',
            description:
                'Attendees can see who accepted, declined, or is pending',
            value: draftEvent.rsvpVisibility,
            onChanged: (value) => ref
                .read(eventDraftProvider.notifier)
                .setRsvpVisibility(value),
          ),

          // ── Public link ────────────────────────────────────────────────
          // Create-only: once the event exists, this is changed via the
          // standalone immediate-effect [PublicLinkToggle] on the event's own
          // screen instead, not here.
          if (editRoomId == null) ...[
            const SizedBox(height: 12),
            EventToggleRow(
              title: 'Public link',
              description:
                  'Anyone with the link can see the title, time, '
                  'location, and RSVP count — not the guest list',
              value: publicLinkEnabled.value,
              onChanged: (value) {
                publicLinkEnabled.value = value;
                ref
                    .read(eventDraftProvider.notifier)
                    .setPublicLinkEnabled(value);
              },
            ),
          ],

          const SizedBox(height: 24),
          Spacer(),

          // ── Action button ───────────────────────────────────────────
          InputDetailsActionBar(editRoomId: editRoomId, event: draftEvent),
        ],
      ),
    ),
    );
  }
}
