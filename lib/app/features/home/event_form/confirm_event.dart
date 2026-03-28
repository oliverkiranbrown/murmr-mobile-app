import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/frosted_card.dart';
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
                  icon: const Icon(Icons.chevron_left, color: Colors.white),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.inviteUsers),
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Confirm Event',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.confirmation),
                ),
              ],
            ),
          ),

          // ── Event summary ───────────────────────────────────────────
          FrostedCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Center(
                  child: Text(
                    draftEvent.title.isEmpty
                        ? 'Untitled Event'
                        : draftEvent.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                // Description
                if (draftEvent.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      draftEvent.description,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],

                Divider(height: 28, color: Colors.white.withValues(alpha: 0.2)),

                // Start time
                _SummaryRow(
                  icon: Icons.play_arrow,
                  label: 'Start',
                  value: _formatDateTime(
                    draftEvent.startDate,
                    draftEvent.startTime,
                  ),
                ),

                // End time
                if (draftEvent.hasEndTime) ...[
                  const SizedBox(height: 10),
                  _SummaryRow(
                    icon: Icons.stop,
                    label: 'End',
                    value: _formatDateTime(
                      draftEvent.endDate,
                      draftEvent.endTime,
                    ),
                  ),
                ],

                // Location
                if (draftEvent.location != null) ...[
                  Divider(
                    height: 24,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  _SummaryRow(
                    icon: Icons.location_on,
                    label: 'Where',
                    value: draftEvent.location!.displayName
                        .split(',')
                        .first
                        .trim(),
                  ),
                ],

                // Invitees
                Divider(height: 24, color: Colors.white.withValues(alpha: 0.2)),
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
                      child: draftEvent.invitedUsers.isEmpty
                          ? Text(
                              'No one invited yet',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            )
                          : Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final user in draftEvent.invitedUsers)
                                  _InviteePill(
                                    name: user.displayName ?? user.userId,
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Spacer(),

          // ── Send button ─────────────────────────────────────────────
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: shadcn.Button(
                enabled: draftEvent.invitedUsers.isNotEmpty,
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: () {
                  ref.read(murmrEventActionsProvider).sendEvent(draftEvent);
                  shadcn.closeDrawer(context);
                },
                child: const Center(child: Text('Send')),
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
// Small shared widgets
// ---------------------------------------------------------------------------

/// A labelled icon + value row used inside the event summary card.
class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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

String _formatDateTime(DateTime? date, shadcn.TimeOfDay? time) {
  if (date == null) return 'Not set';
  final d = '${date.day}/${date.month}/${date.year}';
  if (time == null) return d;
  final t =
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  return '$d • $t';
}
