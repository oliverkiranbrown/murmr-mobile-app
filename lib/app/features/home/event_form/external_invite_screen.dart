import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/invitee_card.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Screen shown after a new event is created, displaying every invitee in a
/// vertical carousel so the organiser can send out-of-app invites and manage
/// existing Matrix invites in one place.
///
/// Each carousel card adapts to the invitee's identity:
/// - Matrix users show a greyed-out "Invited on Murmr" badge; long-press to
///   uninvite (kicks them from the event room after a confirmation dialog).
/// - Non-Matrix users show an "Invite to Murmr" button (opens the event share
///   link) plus an SMS button for each known phone number.
///
/// Reads [externalInviteDataProvider] for the room ID, event title, and full
/// invitee list set by [ConfirmEvent] before navigating here.
class ExternalInviteScreen extends HookConsumerWidget {
  /// Creates an [ExternalInviteScreen].
  const ExternalInviteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(externalInviteDataProvider);
    final controller = useMemoized(() => shadcn.CarouselController());

    void onDone() {
      ref.read(externalInviteDataProvider.notifier).set(null);
      ref
          .read(eventCreationPageProvider.notifier)
          .goTo(EventDrawerPage.inputDetails);
      shadcn.closeDrawer(context);
    }

    String subtitle(List<MurmrProfile> invitees) {
      final nonMatrixCount = invitees
          .where((p) => p.matrixUserId == null)
          .length;
      if (nonMatrixCount == 0) return "Everyone's been invited on Murmr.";
      if (nonMatrixCount == 1) {
        return "1 friend isn't on Murmr yet — tap their card to invite them.";
      }
      return "$nonMatrixCount friends aren't on Murmr yet — tap their cards to invite them.";
    }

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header ────────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                shadcn.GhostButton(
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.confirmation),
                  child: const Icon(Icons.arrow_back, size: 18),
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Invite Friends',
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

          if (data == null || data.invitees.isEmpty)
            const Expanded(child: Center(child: Text('No invitees.')))
          else ...[
            // ── Subtitle ─────────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                subtitle(data.invitees),
                style: TextStyle(
                  color: const Color(0xFF18191B).withValues(alpha: 0.6),
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            // ── Up arrow ────────────────────────────────────────────────────────────
            shadcn.OutlineButton(
              shape: shadcn.ButtonShape.circle,
              onPressed: () =>
                  controller.animatePrevious(const Duration(milliseconds: 400)),
              child: const Icon(Icons.arrow_upward, size: 18),
            ),

            const SizedBox(height: 16),

            // ── Carousel ────────────────────────────────────────────────────────────
            Expanded(
              child: shadcn.Carousel(
                transition: const shadcn.CarouselTransition.sliding(gap: 16),
                alignment: shadcn.CarouselAlignment.start,
                controller: controller,
                direction: Axis.vertical,
                wrap: false,
                sizeConstraint: const shadcn.CarouselFixedConstraint(220),
                itemCount: data.invitees.length,
                itemBuilder: (context, index) {
                  // Non-Matrix users first, Matrix users at the bottom.
                  final sorted = [
                    ...data.invitees.where((p) => p.matrixUserId == null),
                    ...data.invitees.where((p) => p.matrixUserId != null),
                  ];
                  return InviteeCard(
                    profile: sorted[index],
                    roomId: data.roomId,
                    eventTitle: data.eventTitle,
                  );
                },
                disableDraggingVelocity: true,
              ),
            ),

            const SizedBox(height: 16),

            // ── Down arrow ────────────────────────────────────────────────────────────
            shadcn.OutlineButton(
              shape: shadcn.ButtonShape.circle,
              onPressed: () =>
                  controller.animateNext(const Duration(milliseconds: 400)),
              child: const Icon(Icons.arrow_downward, size: 18),
            ),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Invitee card
// ---------------------------------------------------------------------------


// ---------------------------------------------------------------------------
// Avatar
// ---------------------------------------------------------------------------

