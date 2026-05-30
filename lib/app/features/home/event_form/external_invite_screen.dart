import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:url_launcher/url_launcher.dart';
import 'package:murmr_mobile_app/providers/event_drawer_provider.dart';
import 'package:murmr_mobile_app/ui/components/frosted_card.dart';
import 'package:murmr_mobile_app/utils/event_share.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';

/// Screen shown after a new event is created when some invitees have no Matrix
/// account and need to be contacted outside the app.
///
/// Displays a vertical carousel — one card per invitee — each showing the
/// person's name, phone number, and a button that opens the native SMS
/// composer pre-filled with a personalised invite message and the event link.
///
/// Reads [externalInviteDataProvider] for the room ID, event title, and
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

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                const Expanded(
                  child: Center(
                    child: Text(
                      'Send Invites',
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
            const Expanded(child: Center(child: Text('No external invitees.')))
          else ...[
            // ── Subtitle ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                data.invitees.length == 1
                    ? "This person isn't on Murmr yet — send them an invite."
                    : "${data.invitees.length} people aren't on Murmr yet — send them an invite.",
                style: TextStyle(
                  color: const Color(0xFF18191B).withValues(alpha: 0.6),
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            // ── Up arrow ─────────────────────────────────────────────
            shadcn.OutlineButton(
              shape: shadcn.ButtonShape.circle,
              onPressed: () =>
                  controller.animatePrevious(const Duration(milliseconds: 400)),
              child: const Icon(Icons.arrow_upward, size: 18),
            ),

            const SizedBox(height: 16),

            // ── Carousel ─────────────────────────────────────────────
            Expanded(
              child: shadcn.Carousel(
                transition: const shadcn.CarouselTransition.sliding(gap: 16),
                alignment: shadcn.CarouselAlignment.center,
                controller: controller,
                direction: Axis.vertical,
                sizeConstraint: const shadcn.CarouselFixedConstraint(200),
                itemCount: data.invitees.length,
                itemBuilder: (context, index) => _InviteeCard(
                  profile: data.invitees[index],
                  roomId: data.roomId,
                  eventTitle: data.eventTitle,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Down arrow ───────────────────────────────────────────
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

/// A frosted card showing one non-Matrix invitee and their contact options.
class _InviteeCard extends StatelessWidget {
  const _InviteeCard({
    required this.profile,
    required this.roomId,
    required this.eventTitle,
  });

  final MurmrProfile profile;
  final String roomId;
  final String eventTitle;

  Future<void> _launchSms(String phone) async {
    final url = eventShareUrl(roomId);
    final body =
        'Hey ${profile.firstName}! ${eventShareMessage(url, eventTitle)}';
    final uri = Uri(
      scheme: 'sms',
      path: phone,
      queryParameters: {'body': body},
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phoneIdentities = profile.identities
        .where((id) => id.source == MurmrIdentitySource.phone)
        .toList();

    return FrostedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Name + avatar row ───────────────────────────────────────
          Row(
            children: [
              _Avatar(profile: profile),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      style: const TextStyle(
                        color: Color(0xFF18191B),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (profile.phoneNumber != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        profile.phoneNumber!,
                        style: TextStyle(
                          color: const Color(0xFF18191B).withValues(alpha: 0.5),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Contact buttons ─────────────────────────────────────────
          ...phoneIdentities
              .where((id) => id.phoneNumber != null)
              .map(
                (id) => SizedBox(
                  width: double.infinity,
                  child: shadcn.Button(
                    style: const shadcn.ButtonStyle(
                      variance: shadcn.ButtonVariance.primary,
                    ),
                    onPressed: () => _launchSms(id.phoneNumber!),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.message_outlined, size: 16),
                        SizedBox(width: 8),
                        Text('Send SMS invite'),
                      ],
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
// Avatar
// ---------------------------------------------------------------------------

/// A circular avatar showing the profile photo or a monogram fallback.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});

  final MurmrProfile profile;

  @override
  Widget build(BuildContext context) {
    if (profile.avatarUrl != null) {
      return CircleAvatar(
        radius: 22,
        backgroundImage: NetworkImage(profile.avatarUrl.toString()),
      );
    }
    return CircleAvatar(
      radius: 22,
      backgroundColor: const Color(0xFFE48A1B).withValues(alpha: 0.15),
      child: Text(
        profile.displayName.isNotEmpty
            ? profile.displayName[0].toUpperCase()
            : '?',
        style: const TextStyle(
          color: Color(0xFFE48A1B),
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    );
  }
}
