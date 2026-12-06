import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The "Invitees (n)" summary and the horizontal list of who is selected.
///
/// Tapping a row calls [onRemove], so the list doubles as the way to undo a
/// mistaken invite without scrolling back through the contacts.
class SelectedInviteesList extends ConsumerWidget {
  /// The profiles currently invited to the event, in draft order.
  final List<MurmrProfile> invitedUsers;

  /// Called with the profile to drop from the draft when a row is tapped.
  final void Function(MurmrProfile) onRemove;

  /// Creates a [SelectedInviteesList].
  ///
  /// [invitedUsers] — the current selection.
  /// [onRemove] — invoked when a row is tapped.
  const SelectedInviteesList({
    super.key,
    required this.invitedUsers,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Invitees summary ───────────────────────────────────────────────────────
        Center(
          child: Text(
            'Invitees (${invitedUsers.length})',
            style: TextStyle(
              color: Color(0xFF18191B).withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),

        if (invitedUsers.isNotEmpty)
          SizedBox(
            height: 100,
            child: shadcn.ShadcnUI(
              child: ListView.builder(
                itemCount: invitedUsers.length,
                itemBuilder: (context, index) {
                  final p = invitedUsers[index];
                  final asyncPhoto = ref.watch(
                    profileThumbnailProvider(p.userId),
                  );
                  return ListTile(
                    dense: true,
                    leading: CachedAvatar(
                      photo: asyncPhoto,
                      initials: p.displayName.isNotEmpty
                          ? p.displayName[0].toUpperCase()
                          : (p.userId ?? '?')[0].toUpperCase(),
                      size: 36,
                    ),
                    trailing: Tooltip(
                      message: 'Remove',
                      child: Icon(
                        Icons.cancel,
                        color: Color(0xFF18191B).withValues(alpha: 0.5),
                        size: 18,
                      ),
                    ),
                    title: Text(
                      p.displayName,
                      style: const TextStyle(
                        color: Color(0xFF18191B),
                        fontSize: 13,
                      ),
                    ),
                    onTap: () => onRemove(p),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
