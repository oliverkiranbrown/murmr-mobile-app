import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The first letter of [name], or `?` when it is empty.
///
/// Used for the avatar fallback on the profile page.
String profileInitials(String name) =>
    name.isNotEmpty ? name[0].toUpperCase() : '?';

/// One row per platform identity present on [profile].
///
/// [MurmrIdentitySource.webRsvp] identities are skipped: they only exist in an
/// event context (a web RSVP against one event room) and have no meaning on a
/// general profile page.
List<Widget> buildProfileIdentityRows(MurmrProfile profile) {
  final rows = <Widget>[];
  for (final identity in profile.identities) {
    switch (identity.source) {
      case MurmrIdentitySource.matrix:
        if (identity.matrixUserId != null) {
          rows.add(
            IdentityRow(
              icon: Icons.person_outline,
              label: identity.matrixUserId!,
            ),
          );
        }
      case MurmrIdentitySource.phone:
        if (identity.phoneNumber != null) {
          rows.add(
            IdentityRow(
              icon: Icons.phone_outlined,
              label: identity.phoneNumber!,
            ),
          );
        }
      case MurmrIdentitySource.whatsapp:
        if (identity.phoneNumber != null) {
          rows.add(
            IdentityRow(
              icon: Icons.chat_bubble_outline,
              label: '${identity.phoneNumber!} (WhatsApp)',
            ),
          );
        }
      case MurmrIdentitySource.instagram:
        rows.add(
          IdentityRow(
            icon: Icons.grid_view_outlined,
            label: '${identity.displayName} (Instagram)',
          ),
        );
      case MurmrIdentitySource.webRsvp:
        break;
    }
  }
  return rows;
}

/// A single labelled identity row with an icon and a text label.
class IdentityRow extends StatelessWidget {
  /// Creates an identity row.
  const IdentityRow({super.key, required this.icon, required this.label});

  /// Icon representing the platform this identity belongs to.
  final IconData icon;

  /// The identifier shown to the user (Matrix ID, phone number, …).
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Flexible(child: shadcn.Text(label).muted.mono),
        ],
      ),
    );
  }
}
