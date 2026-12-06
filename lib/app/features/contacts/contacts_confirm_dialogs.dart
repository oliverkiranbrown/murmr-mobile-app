import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/friendship_provider.dart';
import 'package:murmr_mobile_app/shared/providers/group_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

// The two destructive confirmations reachable from the contacts screen. Split
// out of the menus so a reviewer can see the wording and the effect of each
// "are you sure?" in one short file.

/// Shows a confirmation dialog and removes the friendship with [profile] on confirmation.
void confirmUnfriend(
  BuildContext context,
  WidgetRef ref,
  MurmrProfile profile,
) {
  shadcn.showDialog(
    context: context,
    builder: (context) => shadcn.ShadcnUI(
      child: shadcn.AlertDialog(
        title: Text('Remove ${profile.displayName}?'),
        content: const Text('This will end your friendship.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await ref
                  .read(relationshipProvider(profile.matrixUserId!).notifier)
                  .unfriend();
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    ),
  );
}
/// Shows a confirmation dialog and deletes [group] on confirmation.
void confirmDeleteGroup(
  BuildContext context,
  WidgetRef ref,
  FriendGroup group,
) {
  shadcn.showDialog(
    context: context,
    builder: (context) => shadcn.ShadcnUI(
      child: shadcn.AlertDialog(
        title: Text('Delete "${group.name}"?'),
        content: const Text(
          'This will remove the group. Your friendships are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await ref.read(groupsProvider.notifier).deleteGroup(group.roomId);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    ),
  );
}
