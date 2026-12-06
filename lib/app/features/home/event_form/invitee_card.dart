import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/invitee_actions.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/invitee_avatar.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/invitee_matrix_badge.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/event_share.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:murmr_mobile_app/shared/ui/warning_popup.dart';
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
            InviteeMatrixBadge(
              isKicking: isKicking.value,
              isUninvited: isUninvited.value,
              onLongPress: (isUninvited.value || isKicking.value)
                  ? null
                  : uninvite,
            ),
          ],
          InviteeActions(
            hasMatrix: hasMatrix,
            isUninvited: isUninvited.value,
            onLaunchEventLink: _launchEventLink,
            onSendInvite: () => _sendInvite(context),
          ),
        ],
      ),
    );
  }
}
