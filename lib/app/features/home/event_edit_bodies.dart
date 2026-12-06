import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/date_time_summary_row.dart';
import 'package:murmr_mobile_app/app/features/home/location_summary_row.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/ui/friend_picker_list.dart';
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
