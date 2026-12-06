import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/confirm_event_summary.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Final confirmation step before the event is created.
///
/// Displays a frosted-glass summary of the draft event (title, description,
/// start/end times, location, and invited users). The Send button is disabled
/// until at least one user has been invited, matching the invite-first
/// requirement.
class ConfirmEvent extends HookConsumerWidget {
  /// Creates a [ConfirmEvent].
  const ConfirmEvent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftEvent = ref.watch(eventDraftProvider);

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.chevron_left,
                    color: Color(0xFF18191B),
                  ),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.inviteUsers),
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Confirm Event',
                      style: TextStyle(
                        color: Color(0xFF18191B),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFF18191B)),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.confirmation),
                ),
              ],
            ),
          ),

          // ── Event summary ───────────────────────────────────────────
          ConfirmEventSummary(event: draftEvent),

          const Spacer(),

          // ── Send button ─────────────────────────────────────────────
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: shadcn.Button(
                enabled:
                    draftEvent.invitedUsers.isNotEmpty &&
                    draftEvent.startDate != null,
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: () async {
                  // Capture all invitees before sendEvent resets the draft.
                  final allInvitees = draftEvent.invitedUsers.toList();
                  final title = draftEvent.title;
                  final roomId = await ref
                      .read(murmrEventActionsProvider)
                      .sendEvent(draftEvent);
                  if (!context.mounted) return;
                  ref
                      .read(externalInviteDataProvider.notifier)
                      .set(
                        ExternalInviteData(
                          roomId: roomId,
                          eventTitle: title,
                          invitees: allInvitees,
                        ),
                      );
                  ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.eventCreated);
                },
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.send_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Send Invites'),
                    ],
                  ),
                ).h4,
              ),
            ),
          ),

          if (draftEvent.startDate == null) ...[
            const SizedBox(height: 6),
            const Center(
              child: Text(
                'A start date is required',
                style: TextStyle(color: Color(0xFFB04040), fontSize: 12),
              ),
            ),
          ],

          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
