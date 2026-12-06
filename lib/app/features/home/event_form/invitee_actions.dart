import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The buttons at the bottom of an invitee card: "Invite to Murmr" for
/// contacts without an account, and "Send Invite" for everyone.
class InviteeActions extends StatelessWidget {
  /// Whether the invitee already has a Matrix account. When true the
  /// "Invite to Murmr" button is hidden, since they can simply accept.
  final bool hasMatrix;

  /// Whether the invitee has been uninvited, which hides the uninvite hint.
  final bool isUninvited;

  /// Opens the public event link, for contacts with no Matrix account.
  final VoidCallback onLaunchEventLink;

  /// Opens the share sheet used to send the invite.
  final VoidCallback onSendInvite;

  /// Creates an [InviteeActions].
  ///
  /// [hasMatrix] — whether the invitee has a Matrix account.
  /// [isUninvited] — whether they have been uninvited already.
  /// [onLaunchEventLink] — opens the event link.
  /// [onSendInvite] — opens the share sheet.
  const InviteeActions({
    super.key,
    required this.hasMatrix,
    required this.isUninvited,
    required this.onLaunchEventLink,
    required this.onSendInvite,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!hasMatrix) ...[
          // ── Non-Matrix invitee: Invite to Murmr ──────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: shadcn.Button(
              style: const shadcn.ButtonStyle(
                variance: shadcn.ButtonVariance.primary,
              ),
              onPressed: onLaunchEventLink,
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
              onPressed: onSendInvite,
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
        if (hasMatrix && !isUninvited)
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
    );
  }
}
