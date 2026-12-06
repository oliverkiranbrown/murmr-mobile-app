// The contacts screen: a sectioned list of friend groups above individual
// contacts, with pull-to-refresh.
//
// The app bar, the empty/error states and every menu or dialog live in their
// own files (contacts_app_bar.dart, contacts_states.dart, contacts_menus.dart,
// contacts_confirm_dialogs.dart)
// so this file only has to describe how the list is composed.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_app_bar.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_confirm_dialogs.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_menus.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_states.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_tiles.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/providers/group_provider.dart';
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
      appBar: const ContactsAppBar(),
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
              return ContactsEmptyState(
                onRefresh: () async => ref.invalidate(contactsProvider),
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
                    return GroupTile(
                      group: item,
                      onTap: () => showGroupMenu(context, ref, item),
                      onLongPress: () => confirmDeleteGroup(context, ref, item),
                    );
                  }

                  // --- Contact (MurmrProfile) tile ---
                  final p = item as MurmrProfile;
                  return ContactTile(
                    profile: p,
                    onTap: () => GoRouter.of(context).go(
                      '/contacts/${Uri.encodeComponent(p.matrixUserId ?? p.phoneNumber ?? p.displayName)}',
                      extra: p,
                    ),
                    onMenuTap: () => showContactMenu(context, ref, p),
                  );
                },
              ),
            );
          },
          error: (err, stack) => ContactsErrorState(
            onRefresh: () async => ref.invalidate(contactsProvider),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
      floatingActionButton: shadcn.IconButton.primary(
        icon: const Icon(Icons.add),
        shape: shadcn.ButtonShape.circle,
        size: shadcn.ButtonSize.large,
        density: shadcn.ButtonDensity.iconDense,
        onPressed: () => openGroupDrawer(context),
      ),
    );
  }
}
