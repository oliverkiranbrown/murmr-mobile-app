import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/providers/event_drawer_provider.dart';
import 'package:murmr_mobile_app/providers/event_provider.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:murmr_mobile_app/ui/components/frosted_card.dart';
import 'package:murmr_mobile_app/ui/components/warning_popup.dart';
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
    final identies = draftEvent.identitySources;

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
          FrostedCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Accent strip — gives the card a poster/ticket header feel
                Container(
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE48A1B), // sandy-clay-500
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(13),
                    ),
                  ),
                ),

                // Title + description
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Column(
                    children: [
                      Text(
                        draftEvent.title.isEmpty
                            ? 'Untitled Event'
                            : draftEvent.title,
                        style: const TextStyle(
                          color: Color(0xFF18191B),
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          height: 1.15,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (draftEvent.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          draftEvent.description,
                          style: TextStyle(
                            color: Color(0xFF18191B).withValues(alpha: 0.6),
                            fontSize: 14,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),

                // Details section (date, location, link)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    children: [
                      Divider(
                        height: 1,
                        color: Color(0xFF18191B).withValues(alpha: 0.1),
                      ),
                      const SizedBox(height: 14),

                      // Start time
                      _DetailLine(
                        icon: Icons.calendar_today_outlined,
                        value: _formatDateTime(
                          draftEvent.startDate,
                          draftEvent.startTime,
                        ),
                      ),

                      // End time
                      if (draftEvent.hasEndTime) ...[
                        const SizedBox(height: 8),
                        _DetailLine(
                          icon: Icons.flag_outlined,
                          value: _formatDateTime(
                            draftEvent.endDate,
                            draftEvent.endTime,
                          ),
                        ),
                      ],

                      // Location
                      if (draftEvent.location != null) ...[
                        const SizedBox(height: 8),
                        _DetailLine(
                          icon: Icons.location_on_outlined,
                          value: draftEvent.location!.displayName
                              .split(',')
                              .first
                              .trim(),
                        ),
                      ],

                      // Link
                      if (draftEvent.linkUrl.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _DetailLine(
                          icon: Icons.link,
                          value: draftEvent.linkLabel.isNotEmpty
                              ? draftEvent.linkLabel
                              : draftEvent.linkUrl,
                        ),
                      ],

                      const SizedBox(height: 14),
                      Divider(
                        height: 1,
                        color: Color(0xFF18191B).withValues(alpha: 0.1),
                      ),
                    ],
                  ),
                ),

                // Guests
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Guests',
                        style: TextStyle(
                          color: Color(0xFF18191B).withValues(alpha: 0.45),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      draftEvent.invitedUsers.isEmpty
                          ? Text(
                              'No one invited yet',
                              style: TextStyle(
                                color: Color(0xFF18191B).withValues(alpha: 0.4),
                                fontSize: 13,
                              ),
                            )
                          : Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final user in draftEvent.invitedUsers)
                                  _InviteePill(name: user.displayName),
                              ],
                            ),
                    ],
                  ),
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
                enabled:
                    draftEvent.invitedUsers.isNotEmpty &&
                    draftEvent.startDate != null,
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: () {
                  if (identies == {MurmrIdentitySource.matrix}) {
                    ref.read(murmrEventActionsProvider).sendEvent(draftEvent);
                    ref
                        .read(eventCreationPageProvider.notifier)
                        .goTo(EventDrawerPage.inputDetails);
                    shadcn.closeDrawer(context);
                  } else {
                    showConfirmDialog(
                      context: context,
                      title: 'Non-Murmr invitees',
                      description:
                          "You've invited someone who isn't on Murmr. "
                          'Would you like to send them an invite now?',
                      confirmLabel: 'Yes, send invite',
                      cancelLabel: 'No, just send',
                      isDestructive: false,
                      onConfirm: () async {
                        // Capture before sendEvent resets the draft.
                        final nonMatrixInvitees = draftEvent.invitedUsers
                            .where((p) => p.matrixUserId == null)
                            .toList();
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
                                invitees: nonMatrixInvitees,
                              ),
                            );
                        ref
                            .read(eventCreationPageProvider.notifier)
                            .goTo(EventDrawerPage.extrernalInvite);
                      },
                      onCancel: () {
                        ref
                            .read(murmrEventActionsProvider)
                            .sendEvent(draftEvent);
                        ref
                            .read(eventCreationPageProvider.notifier)
                            .goTo(EventDrawerPage.inputDetails);
                        shadcn.closeDrawer(context);
                      },
                    );
                  }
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

// ---------------------------------------------------------------------------
// Small shared widgets
// ---------------------------------------------------------------------------

/// A single icon + value line used in the confirm event detail section.
///
/// [icon] — leading icon indicating the detail type.
/// [value] — the detail text to display.
class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: const Color(0xFFE48A1B)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Color(0xFF18191B),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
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
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF7B53B)), // soft-peach-400
      ),
      child: Text(
        name,
        style: const TextStyle(color: Color(0xFF18191B), fontSize: 13),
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
