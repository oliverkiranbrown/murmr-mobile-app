import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/event_share.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/mxc_to_http.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:murmr_mobile_app/shared/ui/warning_popup.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:url_launcher/url_launcher.dart';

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
                  return _InviteeCard(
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

/// A frosted card showing one invitee with action buttons adapted to their
/// available identities.
///
/// - If the profile has a Matrix user ID, shows a greyed-out "Invited on Murmr"
///   badge. Long-pressing the badge opens a confirmation dialog and then kicks
///   the user from the event room.
/// - Otherwise, shows an "Invite to Murmr" button (opens the event share link)
///   and an SMS button for each known phone identity.
class _InviteeCard extends HookConsumerWidget {
  /// Creates an [_InviteeCard].
  ///
  /// [profile] — the invitee's merged profile.
  /// [roomId] — Matrix room ID of the newly created event.
  /// [eventTitle] — event title used to personalise SMS messages.
  const _InviteeCard({
    required this.profile,
    required this.roomId,
    required this.eventTitle,
  });

  final MurmrProfile profile;
  final String roomId;
  final String eventTitle;

  Future<void> _launchEventLink() async {
    final uri = Uri.parse(eventShareUrl(roomId));
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _sendInvite(BuildContext context) {
    final url = eventShareUrl(roomId);
    final message =
        '${randomMessageForInvitee(eventTitle, profile.firstName)}$url';
    return showShareSheet(
      context,
      url: url,
      message: message,
      title: 'Invite ${profile.firstName}',
      displayUrl: eventShareDisplayUrl(roomId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasMatrix = profile.matrixUserId != null;
    final isUninvited = useState(false);
    final isKicking = useState(false);

    Future<void> uninvite() async {
      var confirmed = false;
      await showConfirmDialog(
        context: context,
        title: 'Uninvite',
        description: 'Remove ${profile.firstName} from this event?',
        confirmLabel: 'Uninvite',
        cancelLabel: 'Keep',
        isDestructive: true,
        onConfirm: () => confirmed = true,
      );
      if (!confirmed) return;
      isKicking.value = true;
      try {
        final matrix = await ref.read(matrixServiceProvider.future);
        final room = matrix.client.getRoomById(roomId);
        await room?.kick(profile.matrixUserId!);
        isUninvited.value = true;
      } finally {
        isKicking.value = false;
      }
    }

    return FrostedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Name + avatar row ────────────────────────────────────────────────────────────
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

          if (hasMatrix) ...[
            // ── Matrix invitee: greyed badge, long-press to uninvite ──
            GestureDetector(
              onLongPress: (isUninvited.value || isKicking.value)
                  ? null
                  : uninvite,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF18191B).withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF18191B).withValues(alpha: 0.12),
                  ),
                ),
                child: isKicking.value
                    ? const Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isUninvited.value
                                ? Icons.person_remove_outlined
                                : Icons.check_circle_outline,
                            size: 16,
                            color: const Color(
                              0xFF18191B,
                            ).withValues(alpha: 0.4),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isUninvited.value
                                ? 'Uninvited'
                                : 'Invited on Murmr',
                            style: TextStyle(
                              color: const Color(
                                0xFF18191B,
                              ).withValues(alpha: 0.4),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ] else ...[
            // ── Non-Matrix invitee: Invite to Murmr ──────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                ),
                onPressed: _launchEventLink,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.download_outlined, size: 16),
                    SizedBox(width: 8),
                    Text('Invite to Murmr'),
                  ],
                ),
              ),
            ),
          ],
          // ── Send invite: shown for all invitees ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              width: double.infinity,
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.outline,
                ),
                onPressed: () => _sendInvite(context),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.send_outlined, size: 16),
                    SizedBox(width: 8),
                    Text('Send Invite'),
                  ],
                ),
              ),
            ),
          ),
          if (hasMatrix && !isUninvited.value)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(
                child: Text(
                  'Hold badge to uninvite',
                  style: TextStyle(
                    color: const Color(0xFF18191B).withValues(alpha: 0.5),
                    fontSize: 11,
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
///
/// Converts the `mxc://` avatar URI to raw bytes via the Matrix client before
/// rendering, since Flutter's image loaders only accept `http(s)://` URLs.
class _Avatar extends HookConsumerWidget {
  /// Creates an [_Avatar].
  ///
  /// [profile] — the profile whose avatar or initials are displayed.
  const _Avatar({required this.profile});

  final MurmrProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatarUrl = profile.avatarUrl;

    final imageFuture = useMemoized(() async {
      if (avatarUrl == null) return null;
      final matrix = await ref.read(matrixServiceProvider.future);
      final [serverName, mediaId] = mxcToHttp(avatarUrl.toString());
      return matrix.client.getContent(serverName, mediaId);
    }, [avatarUrl]);

    final imageSnapshot = useFuture(imageFuture);

    if (imageSnapshot.hasData && imageSnapshot.data != null) {
      return CircleAvatar(
        radius: 22,
        backgroundImage: MemoryImage(imageSnapshot.data!.data),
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
