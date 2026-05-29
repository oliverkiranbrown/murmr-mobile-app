import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/providers/friendship_provider.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:murmr_mobile_app/utils/user_status.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Builds the bottom-sheet drawer for confirming a friend request to [profile].
///
/// [profile] must have a non-null [MurmrProfile.matrixUserId] — this drawer
/// is only shown when a Matrix identity is present.
Widget buildFriendInviteDrawer(
  BuildContext context,
  WidgetRef ref,
  MurmrProfile profile,
) {
  final String userId = profile.matrixUserId!;
  final asyncProfilePhoto = ref.watch(profilePhotoProvider(userId));
  final relationship = ref.watch(relationshipProvider(userId)).requireValue;

  return shadcn.ShadcnUI(
    child: SizedBox(
      child: Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            /// Profile Photo
            /// TODO: Implement DRY!!!!!
            SizedBox(height: 8),
            asyncProfilePhoto.when(
              data: (image) {
                return shadcn.Avatar(
                  initials: profile.displayName.isNotEmpty
                      ? profile.displayName[0].toUpperCase()
                      : userId.isNotEmpty
                      ? userId[0].toUpperCase()
                      : '?',
                  provider: image != null ? MemoryImage(image.data) : null,
                  size: 130,
                );
              },
              error: (e, _) => Center(child: Text('Error: $e')),
              loading: () => Center(child: CircularProgressIndicator()),
            ),
            SizedBox(height: 12),

            /// Text explanation
            Text('Send Invite?').h4,
            SizedBox(height: 8),
            Text(
              'Would you like to send a friend request to ${profile.displayName} ($userId)?',
              textAlign: TextAlign.center,
            ).textMuted,
            SizedBox(height: 12),

            /// Button to send request
            Padding(
              padding: EdgeInsetsGeometry.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                /// Column of buttons (send invite and cancel)
                children: [
                  shadcn.Button.primary(
                    enabled: relationship == FriendshipStatus.noRelationship,
                    child: Padding(
                      padding: EdgeInsetsGeometry.all(8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(shadcn.BootstrapIcons.personAdd),
                          SizedBox(width: 8),
                          Text('Send Request?'),
                        ],
                      ),
                    ),

                    /// -------------------------------
                    /// --- Send friendshup invite ----
                    /// -------------------------------
                    onPressed: () async {
                      if (relationship == FriendshipStatus.noRelationship) {
                        await ref
                            .read(relationshipProvider(userId).notifier)
                            .sendRequest();
                      }
                      if (context.mounted) await shadcn.closeSheet(context);
                    },
                  ),

                  /// Send
                  SizedBox(height: 8),

                  /// Cancel
                  shadcn.Button.text(
                    child: Text('Cancel'),
                    onPressed: () => shadcn.closeSheet(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
