import 'package:flutter/material.dart';

/// The greyed-out "Invited on Murmr" badge shown for invitees who already have
/// a Matrix account.
///
/// Unlike contacts without an account, a Matrix invitee has nothing to do but
/// wait, so the badge is inert apart from a long-press that offers to uninvite.
class InviteeMatrixBadge extends StatelessWidget {
  /// Whether the uninvite request is in flight; swaps the badge for a spinner.
  final bool isKicking;

  /// Whether the invitee has been kicked; the badge then reads "Uninvited".
  final bool isUninvited;

  /// Long-press handler that starts the uninvite flow, or null to disable it.
  final VoidCallback? onLongPress;

  /// Creates an [InviteeMatrixBadge].
  ///
  /// [isKicking] — true while the request is in flight.
  /// [isUninvited] — true once the invitee has been removed.
  /// [onLongPress] — the uninvite gesture, or null.
  const InviteeMatrixBadge({
    super.key,
    required this.isKicking,
    required this.isUninvited,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: (isUninvited || isKicking) ? null : onLongPress,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF18191B).withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFF18191B).withValues(alpha: 0.12),
          ),
        ),
        child: isKicking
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
                    isUninvited
                        ? Icons.person_remove_outlined
                        : Icons.check_circle_outline,
                    size: 16,
                    color: const Color(0xFF18191B).withValues(alpha: 0.4),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isUninvited ? 'Uninvited' : 'Invited on Murmr',
                    style: TextStyle(
                      color: const Color(0xFF18191B).withValues(alpha: 0.4),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
