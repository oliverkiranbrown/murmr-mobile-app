import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_drawer.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_filter_provider.dart';
import 'package:murmr_mobile_app/shared/providers/friendship_provider.dart';
import 'package:murmr_mobile_app/shared/providers/group_provider.dart';
import 'package:murmr_mobile_app/shared/providers/hidden_contacts_provider.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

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
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(contactsProvider),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: 400,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 56,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No contacts yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Search for friends to add them',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(contactsProvider),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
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
                      onTap: () => _showGroupMenu(context, ref, item),
                      onLongPress: () => _confirmDeleteGroup(context, ref, item),
                    );
                  }

                  // --- Contact (MurmrProfile) tile ---
                  final p = item as MurmrProfile;
                  return _ContactTile(
                    profile: p,
                    onTap: () => GoRouter.of(context).go(
                      '/contacts/\${Uri.encodeComponent(p.matrixUserId ?? p.phoneNumber ?? p.displayName)}',
                      extra: p,
                    ),
                    onMenuTap: () => _showContactMenu(context, ref, p),
                  );
                },
              ),
            );
          },
          error: (err, stack) => RefreshIndicator(
            onRefresh: () async => ref.invalidate(contactsProvider),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: 400,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_off_outlined,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Could not load contacts',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pull down to try again',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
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

  /// Opens a bottom-sheet menu with actions for [profile].
  ///
  /// Options shown depend on whether the contact is a Matrix user:
  /// - Matrix contacts: "View profile", "View events", "Remove friend"
  /// - Phone-only contacts: "View profile", "Hide contact"
  void _showContactMenu(
    BuildContext context,
    WidgetRef ref,
    MurmrProfile profile,
  ) {
    final isMatrixUser = profile.matrixUserId != null;

    shadcn.openDrawer(
      context: context,
      builder: (ctx) => _OptionsSheet(
        title: profile.displayName,
        options: [
          _MenuOption(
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
            _MenuOption(
              icon: Icons.event_outlined,
              label: 'View events',
              onTap: () {
                shadcn.closeDrawer(ctx);
                _navigateToFilteredEvents(context, ref, [profile]);
              },
            ),
          if (isMatrixUser)
            _MenuOption(
              icon: Icons.person_remove_outlined,
              label: 'Remove friend',
              isDestructive: true,
              onTap: () {
                shadcn.closeDrawer(ctx);
                _confirmUnfriend(context, ref, profile);
              },
            ),
          if (!isMatrixUser)
            _MenuOption(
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
  void _showGroupMenu(BuildContext context, WidgetRef ref, FriendGroup group) {
    shadcn.openDrawer(
      context: context,
      builder: (ctx) => _OptionsSheet(
        title: group.name,
        options: [
          _MenuOption(
            icon: Icons.edit_outlined,
            label: 'Edit group',
            onTap: () {
              shadcn.closeDrawer(ctx);
              _openGroupDrawer(context, group: group);
            },
          ),
          _MenuOption(
            icon: Icons.event_outlined,
            label: 'Create event',
            onTap: () {
              shadcn.closeDrawer(ctx);
              _openEventDrawerWithInvitees(context, ref, group.members);
            },
          ),
          if (group.members.isNotEmpty)
            _MenuOption(
              icon: Icons.filter_list,
              label: 'View events',
              onTap: () {
                shadcn.closeDrawer(ctx);
                _navigateToFilteredEvents(context, ref, group.members);
              },
            ),
          _MenuOption(
            icon: Icons.delete_outline,
            label: 'Delete group',
            isDestructive: true,
            onTap: () {
              shadcn.closeDrawer(ctx);
              _confirmDeleteGroup(context, ref, group);
            },
          ),
        ],
      ),
      position: shadcn.OverlayPosition.bottom,
    );
  }

  /// Opens the event creation drawer with [invitees] pre-populated in the draft.
  void _openEventDrawerWithInvitees(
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
  void _navigateToFilteredEvents(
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
  void _confirmUnfriend(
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
// Contact tile widget
// ---------------------------------------------------------------------------

/// A list tile representing a single contact [MurmrProfile].
///
/// Shows the contact avatar, name, Matrix ID or phone number, and a
/// trailing menu button that opens [_showContactMenu].
class _ContactTile extends ConsumerWidget {
  final MurmrProfile profile;
  final VoidCallback onTap;
  final VoidCallback onMenuTap;

  const _ContactTile({
    required this.profile,
    required this.onTap,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfilePhoto = ref.watch(
      profileThumbnailProvider(profile.matrixUserId),
    );

    return ListTile(
      leading: CachedAvatar(
        photo: asyncProfilePhoto,
        initials: profile.displayName.isNotEmpty
            ? profile.displayName[0].toUpperCase()
            : '?',
        size: 50,
      ),
      title: Text(profile.displayName),
      subtitle: Text(profile.matrixUserId ?? profile.phoneNumber ?? '').mono,
      trailing: IconButton(
        icon: const Icon(Icons.more_vert, size: 20),
        onPressed: onMenuTap,
      ),
      onTap: onTap,
    );
  }
}

// ---------------------------------------------------------------------------
// Group tile widget
// ---------------------------------------------------------------------------

/// A list tile representing a single [FriendGroup].
///
/// Shows the group avatar (initials fallback), name, and member count.
/// [onTap] opens the group options menu; [onLongPress] triggers the delete flow.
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
    final memberCount = group.members.length;
    final subtitle = memberCount == 1 ? '1 member' : '$memberCount members';
    final asyncAvatar = ref.watch(roomAvatarProvider(group.roomId));

    return ListTile(
      leading: CachedAvatar(
        photo: asyncAvatar,
        initials: group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
        size: 50,
      ),
      title: Text(group.name),
      subtitle: Text(subtitle).mono,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

// ---------------------------------------------------------------------------
// Options bottom sheet
// ---------------------------------------------------------------------------

/// A menu option displayed in [_OptionsSheet].
class _MenuOption {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _MenuOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });
}

/// A bottom-sheet listing action options for a contact or group.
///
/// Shows a [title] at the top and a vertical list of [_MenuOption] tiles.
/// Destructive options are displayed in red.
class _OptionsSheet extends StatelessWidget {
  final String title;
  final List<_MenuOption> options;

  const _OptionsSheet({required this.title, required this.options});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 16),
            child: shadcn.Text(title).h4,
          ),
          ...options.map(
            (opt) => ListTile(
              leading: Icon(
                opt.icon,
                color: opt.isDestructive ? Colors.red : null,
              ),
              title: Text(
                opt.label,
                style: opt.isDestructive
                    ? const TextStyle(color: Colors.red)
                    : null,
              ),
              onTap: opt.onTap,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
