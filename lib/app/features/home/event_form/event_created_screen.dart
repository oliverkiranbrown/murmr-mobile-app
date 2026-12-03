import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_created_header.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_created_sections.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Terminal confirmation screen shown after a new event has been created.
///
/// This is the final page of the create-event drawer and is intentionally
/// **non-navigable**: by the time it appears the draft has already been reset
/// by `MurmrEventActions.sendEvent`, so any "back" control would reveal an
/// emptied form — the bug fixed in issue #71. The only exit is "Done".
///
/// It makes the invite outcome explicit by splitting invitees into two labelled
/// sections:
///   - "Invited on Murmr" — profiles with a Matrix account, who have already
///     received a room invite (see [InvitedOnMurmrSection]).
///   - "Not on Murmr yet" — profiles without a Matrix account, each with an
///     external-invite action (see [NotOnMurmrYetSection]).
///
/// Reads [externalInviteDataProvider] for the room ID, event title and full
/// invitee list, which `ConfirmEvent` sets just before navigating here.
class EventCreatedScreen extends ConsumerWidget {
  /// Creates an [EventCreatedScreen].
  const EventCreatedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(externalInviteDataProvider);
    final invitees = data?.invitees ?? const [];
    final invitedOnMurmr = invitees
        .where((p) => p.matrixUserId != null)
        .toList();
    final notOnMurmr = invitees.where((p) => p.matrixUserId == null).toList();

    // The only exit: clear the transient data, reset the drawer to its first
    // step so the next "+" starts fresh, then close the drawer.
    void onDone() {
      ref.read(externalInviteDataProvider.notifier).set(null);
      ref
          .read(eventCreationPageProvider.notifier)
          .goTo(EventDrawerPage.inputDetails);
      shadcn.closeDrawer(context);
    }

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // ── Header ─────────────────────────────────────────────────────
          // No leading control: there is deliberately no way back (#71).
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                // Balances the Done button so the title stays centred.
                const SizedBox(width: 44),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Event Created',
                      style: TextStyle(
                        color: Color(0xFF18191B),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                shadcn.GhostButton(
                  onPressed: onDone,
                  child: const Text('Done'),
                ),
              ],
            ),
          ),

          // ── Body ───────────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  EventCreatedHeader(eventTitle: data?.eventTitle ?? ''),
                  const SizedBox(height: 28),
                  InvitedOnMurmrSection(invitees: invitedOnMurmr),
                  const SizedBox(height: 24),
                  NotOnMurmrYetSection(
                    invitees: notOnMurmr,
                    roomId: data?.roomId ?? '',
                    eventTitle: data?.eventTitle ?? '',
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
