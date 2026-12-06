import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_tiles.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_drawer.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_filter_provider.dart';
import 'package:murmr_mobile_app/shared/providers/friendship_provider.dart';
import 'package:murmr_mobile_app/shared/providers/group_provider.dart';
import 'package:murmr_mobile_app/shared/providers/hidden_contacts_provider.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

// The menus, sheets and confirmation dialogs reachable from the contacts
// screen. Kept as plain functions so [ContactsScreen] stays about composing
// the list; each one is a self-contained user gesture.

/// Opens a bottom-sheet menu with actions for [profile].
///
/// Options shown depend on whether the contact is a Matrix user:
/// - Matrix contacts: "View profile", "View events", "Remove friend"
/// - Phone-only contacts: "View profile", "Hide contact"
void showContactMenu(
  BuildContext context,
  WidgetRef ref,
  MurmrProfile profile,
) {
  final isMatrixUser = profile.matrixUserId != null;

  shadcn.openDrawer(
    context: context,
    builder: (ctx) => OptionsSheet(
      title: profile.displayName,
      options: [
        MenuOption(
          icon: Icons.person_outline,
          label: 'View profile',
          onTap: () {
            shadcn.closeDrawer(ctx);
            GoRouter.of(context).go(
              '/contacts/\${Uri.encodeComponent(profile.matrixUserId ?? profile.phoneNumber ?? profile.displayName)}',
              extra: profile,
            );
          },
        ),
        if (isMatrixUser)
          MenuOption(
            icon: Icons.event_outlined,
            label: 'View events',
            onTap: () {
              shadcn.closeDrawer(ctx);
              navigateToFilteredEvents(context, ref, [profile]);
            },
          ),
        if (isMatrixUser)
          MenuOption(
            icon: Icons.person_remove_outlined,
            label: 'Remove friend',
            isDestructive: true,
            onTap: () {
              shadcn.closeDrawer(ctx);
              confirmUnfriend(context, ref, profile);
            },
          ),
        if (!isMatrixUser)
          MenuOption(
            icon: Icons.visibility_off_outlined,
            label: 'Hide contact',
            isDestructive: true,
            onTap: () async {
              await shadcn.closeDrawer(ctx);
              await ref
                  .read(hiddenContactsProvider.notifier)
                  .hide(profile.selectionKey);
            },
          ),
      ],
    ),
    position: shadcn.OverlayPosition.bottom,
  );
}

/// Opens a bottom-sheet menu with actions for [group].
///
/// Options: "Edit group", "Create event", "View events", "Delete group".
void showGroupMenu(BuildContext context, WidgetRef ref, FriendGroup group) {
  shadcn.openDrawer(
    context: context,
    builder: (ctx) => OptionsSheet(
      title: group.name,
      options: [
        MenuOption(
          icon: Icons.edit_outlined,
          label: 'Edit group',
          onTap: () {
            shadcn.closeDrawer(ctx);
            openGroupDrawer(context, group: group);
          },
        ),
        MenuOption(
          icon: Icons.event_outlined,
          label: 'Create event',
          onTap: () {
            shadcn.closeDrawer(ctx);
            openEventDrawerWithInvitees(context, ref, group.members);
          },
        ),
        if (group.members.isNotEmpty)
          MenuOption(
            icon: Icons.filter_list,
            label: 'View events',
            onTap: () {
              shadcn.closeDrawer(ctx);
              navigateToFilteredEvents(context, ref, group.members);
            },
          ),
        MenuOption(
          icon: Icons.delete_outline,
          label: 'Delete group',
          isDestructive: true,
          onTap: () {
            shadcn.closeDrawer(ctx);
            confirmDeleteGroup(context, ref, group);
          },
        ),
      ],
    ),
    position: shadcn.OverlayPosition.bottom,
  );
}

/// Opens the event creation drawer with [invitees] pre-populated in the draft.
void openEventDrawerWithInvitees(
  BuildContext context,
  WidgetRef ref,
  List<MurmrProfile> invitees,
) {
  final draft = ref.read(eventDraftProvider.notifier);
  draft.reset();
  for (final profile in invitees) {
    draft.toggleInvite(profile);
  }
  shadcn.openDrawer(
    context: context,
    builder: (context) => const EventCreationDrawer(),
    position: shadcn.OverlayPosition.bottom,
  );
}

/// Navigates to the home screen filtered by events involving [profiles].
///
/// Filters the event list to show only events where any of the given
/// [profiles] are invited or attending. Switches to month view so the
/// user is more likely to see matching events without needing to navigate
/// dates manually.
void navigateToFilteredEvents(
  BuildContext context,
  WidgetRef ref,
  List<MurmrProfile> profiles,
) {
  final userIds = profiles
      .where((p) => p.matrixUserId != null)
      .map((p) => p.matrixUserId!)
      .toSet();
  ref.read(eventFilterProvider.notifier).filterByUsers(userIds);
  // Switch to month view for broadest date coverage.
  while (ref.read(timeViewProvider) != TimeView.month) {
    ref.read(timeViewProvider.notifier).cycle();
  }
  GoRouter.of(context).go('/home');
}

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
        title: Text('Remove \${profile.displayName}?'),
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

/// Opens the [GroupDrawer] for creating a new group, or editing [group].
void openGroupDrawer(BuildContext context, {FriendGroup? group}) {
  shadcn.openDrawer(
    context: context,
    builder: (context) => GroupDrawer(existingGroup: group),
    position: shadcn.OverlayPosition.bottom,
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
        title: Text('Delete "\${group.name}"?'),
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
