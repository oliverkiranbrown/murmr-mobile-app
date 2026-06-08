import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_drawer.dart';
import 'package:murmr_mobile_app/providers/friendship_provider.dart';
import 'package:murmr_mobile_app/providers/group_provider.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/utils/friend_group.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../providers/contact_providers.dart';

/// Screen for contacts page.
///
/// Shows a "Groups" section (friend groups owned by the current user) above
/// the individual friends list. A FAB opens the [GroupDrawer] for creating
/// a new group. Tapping an existing group opens it for editing; long-pressing
/// shows a delete confirmation.
///
/// TODO (shorter-term):
/// - Add a search bar so you can add friends from across the matrix network
/// - Make those new friends appear in the contact UI
/// - Have some difference between the people who are just on your contact list
///   and the people who you've added through the app
/// - Make the search list also include people from the contact list
/// - Create some ability to send a friend request
/// - Store pending contacts on the contacts page
///
/// TODO (longer-term):
/// - Ability to import contacts from phone.
/// - Manipulating and viewing the list of contacts.
/// - Better permissions handling
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncContacts = ref.watch(contactsProvider);
    final asyncGroups = ref.watch(groupsProvider);

    return Scaffold(
      appBar: AppBar(
        title: SafeArea(top: true, child: shadcn.Text('Contacts').h4),
        actions: [
          shadcn.IconButton.link(
            icon: Icon(shadcn.BootstrapIcons.personAdd),
            size: shadcn.ButtonSize(1.2),
            onPressed: () {
              GoRouter.of(context).go('/contacts/requests');
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: shadcn.Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  GoRouter.of(context).go('/contacts/search');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        shadcn.RadixIcons.magnifyingGlass,
                        size: 18,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Search for contacts',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: shadcn.ShadcnUI(
        child: asyncContacts.when(
          data: (contactsList) {
            // Build a unified, sectioned list: groups first, then individuals.
            final groups = asyncGroups.asData?.value ?? [];

            // Each item in the flat list is either a header String, a
            // FriendGroup, or a Profile. Using dynamic keeps the builder simple.
            final items = <dynamic>[];

            if (groups.isNotEmpty) {
              items.add('Groups');
              items.addAll(groups);
            }

            if (contactsList.isNotEmpty) {
              items.add('Friends');
              items.addAll(contactsList);
            }

            if (items.isEmpty) {
              return const Center(child: Text('No contacts yet.'));
            }

            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];

                // --- Section header ---
                if (item is String) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: shadcn.Text(item).muted.small.mono,
                  );
                }

                // --- Group tile ---
                if (item is FriendGroup) {
                  return _GroupTile(
                    group: item,
                    onTap: () => _openGroupDrawer(context, group: item),
                    onLongPress: () => _confirmDeleteGroup(context, ref, item),
                  );
                }

                // --- Contact (MurmrProfile) tile ---
                final p = item as MurmrProfile;
                final asyncProfilePhoto = ref.watch(
                  profileThumbnailProvider(p.matrixUserId),
                );
                return ListTile(
                  leading: asyncProfilePhoto.when(
                    data: (image) => shadcn.Avatar(
                      initials: p.displayName.isNotEmpty
                          ? p.displayName[0].toUpperCase()
                          : '?',
                      provider: image != null ? MemoryImage(image.data) : null,
                      size: 50,
                    ),
                    error: (e, _) => Text('Error $e'),
                    loading: () => const CircularProgressIndicator(),
                  ),
                  title: Text(p.displayName),
                  subtitle: Text(p.matrixUserId ?? p.phoneNumber ?? '').mono,
                  trailing: p.matrixUserId == null
                      ? const Icon(Icons.phone, size: 16, color: Colors.grey)
                      : null,
                  onTap: () => GoRouter.of(context).go(
                    '/contacts/${Uri.encodeComponent(p.matrixUserId ?? p.phoneNumber ?? p.displayName)}',
                    extra: p,
                  ),
                  onLongPress: p.matrixUserId != null
                      ? () => _confirmUnfriend(context, ref, p)
                      : null,
                );
              },
            );
          },
          error: (err, stack) => Center(child: Text('Error: $err')),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
      floatingActionButton: shadcn.IconButton.primary(
        icon: const Icon(Icons.add),
        shape: shadcn.ButtonShape.circle,
        size: shadcn.ButtonSize.large,
        density: shadcn.ButtonDensity.iconDense,
        onPressed: () => _openGroupDrawer(context),
      ),
    );
  }

  /// Shows a confirmation dialog and removes the friendship with [profile] on confirmation.
  void _confirmUnfriend(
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

  /// Opens the [GroupDrawer] for creating a new group, or editing [group].
  void _openGroupDrawer(BuildContext context, {FriendGroup? group}) {
    shadcn.openDrawer(
      context: context,
      builder: (context) => GroupDrawer(existingGroup: group),
      position: shadcn.OverlayPosition.bottom,
    );
  }

  /// Shows a confirmation dialog and deletes [group] on confirmation.
  void _confirmDeleteGroup(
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
                await ref
                    .read(groupsProvider.notifier)
                    .deleteGroup(group.roomId);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Group tile widget
// ---------------------------------------------------------------------------

/// A list tile representing a single [FriendGroup].
///
/// Shows the group avatar (initials fallback), name, and member count.
/// [onTap] opens the edit drawer; [onLongPress] triggers the delete flow.
class _GroupTile extends ConsumerWidget {
  final FriendGroup group;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _GroupTile({
    required this.group,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    print(group.members);

    final memberCount = group.members.length;
    final subtitle = memberCount == 1 ? '1 member' : '$memberCount members';
    final asyncAvatar = ref.watch(roomAvatarProvider(group.roomId));

    return ListTile(
      leading: asyncAvatar.when(
        data: (image) => shadcn.Avatar(
          initials: group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
          provider: image != null ? MemoryImage(image.data) : null,
          size: 50,
        ),
        error: (e, _) => shadcn.Avatar(
          initials: group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
          size: 50,
        ),
        loading: () => const CircularProgressIndicator(strokeWidth: 2),
      ),
      title: Text(group.name),
      subtitle: Text(subtitle).mono,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
