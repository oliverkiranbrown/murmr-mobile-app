import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/contact_providers.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/providers/group_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/ui/components/friend_picker_list.dart';
import 'package:hudl_mobile_app/utils/friend_group.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Step of the event creation/edit flow that lets the user invite friends.
///
/// Layout:
///   1. **Groups** section — tapping a group row calls
///      [EventDraftNotifier.toggleInviteGroup], which adds all its members if
///      none are invited, or removes them all if any are. The icon reflects
///      the current state (checked / unchecked).
///   2. **Friends** section — individual contacts via [FriendPickerList].
///   3. **Invitees** summary and a confirm button.
///
/// In **create** mode ([editRoomId] is `null`) the confirm button navigates to
/// the confirmation step. In **edit** mode it calls
/// [murmrEventActionsProvider]`.inviteUsersToEvent` on the existing room and
/// closes the drawer.
///
/// [editRoomId] — Matrix room ID of the event being edited, or `null` for a
///   new event.
class InviteFriends extends HookConsumerWidget {
  /// Creates an [InviteFriends].
  ///
  /// [editRoomId] — when non-null, confirming calls `inviteUsersToEvent`
  ///   instead of navigating to the confirmation step.
  const InviteFriends({super.key, this.editRoomId});

  final String? editRoomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncContacts = ref.watch(contactsProvider);
    final groups = ref.watch(groupsProvider).asData?.value ?? [];
    final invitedUsers = ref.watch(eventDraftProvider).invitedUsers;
    final notifier = ref.read(eventDraftProvider.notifier);

    // Pre-compute the set of invited IDs for O(1) lookups below.
    final invitedIds = invitedUsers.map((u) => u.userId).toSet();

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Title bar
          AppBar(
            title: Center(child: shadcn.Text('Invite Friends').h4),
            leading: shadcn.IconButton(
              icon: const Icon(Icons.chevron_left),
              variance: shadcn.ButtonStyle.ghost(),
              onPressed: () => ref
                  .read(eventCreationPageProvider.notifier)
                  .goTo(EventDrawerPage.inputDetails),
            ),
            actions: [
              shadcn.IconButton(
                icon: const Icon(Icons.chevron_right),
                variance: shadcn.ButtonStyle.ghost(),
                onPressed: () => ref
                    .read(eventCreationPageProvider.notifier)
                    .goTo(EventDrawerPage.confirmation),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // --- Groups section (non-scrolling; groups are typically few)
          if (groups.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 4),
              child: shadcn.Text('Groups').muted.small,
            ),
            ...groups.map(
              (group) => _GroupInviteTile(
                group: group,
                invitedIds: invitedIds,
                onTap: () => notifier.toggleInviteGroup(group),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // --- Friends section header
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 0, 4),
            child: shadcn.Text('Friends').muted.small,
          ),

          // --- Individual friends list (scrollable)
          Expanded(
            child: shadcn.ShadcnUI(
              child: asyncContacts.when(
                data: (contacts) => FriendPickerList(
                  contacts: contacts,
                  selectedIds: invitedIds,
                  onToggle: notifier.toggleInvite,
                ),
                error: (e, _) => Center(child: Text('Error: $e')),
                loading: () => const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),

          // --- Divider
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // --- Invitees summary
          Center(child: shadcn.Text('Invitees').h4.muted),
          const SizedBox(height: 16),
          Expanded(
            child: shadcn.ShadcnUI(
              child: ListView.builder(
                itemCount: invitedUsers.length,
                itemBuilder: (context, index) {
                  final p = invitedUsers[index];
                  final asyncPhoto = ref.watch(
                    profileThumbnailProvider(p.userId),
                  );
                  return ListTile(
                    leading: asyncPhoto.when(
                      data: (image) => shadcn.Avatar(
                        initials: p.displayName?.isNotEmpty ?? false
                            ? p.displayName![0].toUpperCase()
                            : p.userId[0].toUpperCase(),
                        provider: image != null
                            ? MemoryImage(image.data)
                            : null,
                        size: 50,
                      ),
                      error: (e, _) => Text('Error $e'),
                      loading: () =>
                          const CircularProgressIndicator(strokeWidth: 2),
                    ),
                    trailing: const AnimatedSwitcher(
                      duration: Duration(milliseconds: 200),
                      child: Icon(Icons.cancel),
                    ),
                    title: Text(p.displayName ?? p.userId),
                    subtitle: Text(p.userId),
                    onTap: () => notifier.toggleInvite(p),
                  );
                },
              ),
            ),
          ),

          // --- Confirm button
          // Edit mode: invite new users to the existing room and close.
          // Create mode: navigate to the confirmation step.
          shadcn.ShadcnUI(
            child: shadcn.Card(
              padding: const EdgeInsets.all(24),
              child: shadcn.Button(
                enabled: invitedUsers.isNotEmpty,
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.normal,
                ),
                onPressed: editRoomId != null
                    ? () {
                        ref
                            .read(murmrEventActionsProvider)
                            .inviteUsersToEvent(editRoomId!, invitedUsers);
                        shadcn.closeDrawer(context);
                      }
                    : () => ref
                          .read(eventCreationPageProvider.notifier)
                          .goTo(EventDrawerPage.confirmation),
                child: shadcn.Text(
                  editRoomId != null ? 'Save Invitees' : 'Confirm selection',
                ).h4.center(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Group invite tile
// ---------------------------------------------------------------------------

/// A single group row in the [InviteFriends] groups section.
///
/// Shows the group avatar (fetched server-direct via [roomAvatarProvider]),
/// name, and member count. The trailing icon reflects whether any of the
/// group's members are currently in the invite list:
///   - **Some/all invited** → green [Icons.check_circle] (tapping removes them)
///   - **None invited** → [Icons.group_add_outlined] (tapping adds them)
class _GroupInviteTile extends ConsumerWidget {
  final FriendGroup group;
  final Set<String> invitedIds;
  final VoidCallback onTap;

  const _GroupInviteTile({
    required this.group,
    required this.invitedIds,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memberCount = group.members.length;
    final subtitle = memberCount == 1 ? '1 member' : '$memberCount members';
    final asyncAvatar = ref.watch(roomAvatarProvider(group.roomId));

    final anyInvited = group.members.any((m) => invitedIds.contains(m.userId));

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
      subtitle: Text(subtitle),
      trailing: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: anyInvited
            ? const Icon(
                Icons.check_circle,
                key: ValueKey('checked'),
                color: Colors.green,
              )
            : const Icon(Icons.group_add_outlined, key: ValueKey('unchecked')),
      ),
      onTap: onTap,
    );
  }
}
