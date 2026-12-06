import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/event_share.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/mxc_to_http.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:murmr_mobile_app/shared/ui/warning_popup.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:url_launcher/url_launcher.dart';

/// A frosted card showing one invitee with action buttons adapted to their
/// available identities.
///
/// - If the profile has a Matrix user ID, shows a greyed-out "Invited on Murmr"
///   badge. Long-pressing the badge opens a confirmation dialog and then kicks
///   the user from the event room.
/// - Otherwise, shows an "Invite to Murmr" button (opens the event share link)
///   and an SMS button for each known phone identity.
class InviteeCard extends HookConsumerWidget {
  /// Creates an [InviteeCard].
  ///
  /// [profile] — the invitee's merged profile.
  /// [roomId] — Matrix room ID of the newly created event.
  /// [eventTitle] — event title used to compose the invite message.
  const InviteeCard({super.key, 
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
    // One non-personalised message for every invitee (#73).
    final message = eventShareMessage(url, eventTitle);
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
              InviteeAvatar(profile: profile),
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
/// A circular avatar showing the profile photo or a monogram fallback.
///
/// Converts the `mxc://` avatar URI to raw bytes via the Matrix client before
/// rendering, since Flutter's image loaders only accept `http(s)://` URLs.
class InviteeAvatar extends HookConsumerWidget {
  /// Creates an [InviteeAvatar].
  ///
  /// [profile] — the profile whose avatar or initials are displayed.
  const InviteeAvatar({super.key, required this.profile});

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
