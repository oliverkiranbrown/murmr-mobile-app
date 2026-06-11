import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/providers/contact_providers.dart';
import 'package:murmr_mobile_app/providers/event_drawer_provider.dart';
import 'package:murmr_mobile_app/providers/event_provider.dart';
import 'package:murmr_mobile_app/providers/group_provider.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/ui/components/friend_picker_list.dart';
import 'package:murmr_mobile_app/ui/components/frosted_card.dart';
import 'package:murmr_mobile_app/utils/friend_group.dart';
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

    // Pre-compute the set of invited Matrix IDs for O(1) lookups below.
    // whereType<String> excludes web-RSVP profiles that have no Matrix account.
    final invitedIds = invitedUsers
        .map((u) => u.userId ?? u.phoneNumber)
        .whereType<String>()
        .toSet();

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(
                    Icons.chevron_left,
                    color: Color(0xFF18191B),
                  ),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.inputDetails),
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Invite Friends',
                      style: TextStyle(
                        color: Color(0xFF18191B),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Confirm selection',
                  icon: const Icon(
                    Icons.chevron_right,
                    color: Color(0xFF18191B),
                  ),
                  onPressed: () => ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.confirmation),
                ),
              ],
            ),
          ),

          // ── Groups section ──────────────────────────────────────────
          if (groups.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 0, 6),
              child: Text(
                'GROUPS',
                style: TextStyle(
                  color: Color(0xFF18191B).withValues(alpha: 0.55),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            // Cap height so many groups don't crush the friends list.
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 168),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    ...groups.map(
                      (group) => _GroupInviteTile(
                        group: group,
                        invitedIds: invitedIds,
                        onTap: () => notifier.toggleInviteGroup(group),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ── Friends section ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 0, 6),
            child: Text(
              'FRIENDS',
              style: TextStyle(
                color: Color(0xFF18191B).withValues(alpha: 0.55),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
          ),

          Expanded(
            child: shadcn.ShadcnUI(
              child: asyncContacts.when(
                data: (contacts) => FriendPickerList(
                  contacts: contacts,
                  selectedIds: invitedIds,
                  onToggle: notifier.toggleInvite,
                ),
                error: (e, _) => Center(
                  child: Text(
                    'Error: $e',
                    style: const TextStyle(color: Color(0xFF18191B)),
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Divider(color: Color(0xFF18191B).withValues(alpha: 0.2)),
          const SizedBox(height: 12),

          // ── Invitees summary ────────────────────────────────────────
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
                      leading: asyncPhoto.when(
                        data: (image) => shadcn.Avatar(
                          initials: p.displayName.isNotEmpty
                              ? p.displayName[0].toUpperCase()
                              : (p.userId ?? '?')[0].toUpperCase(),
                          provider: image != null
                              ? MemoryImage(image.data)
                              : null,
                          size: 36,
                        ),
                        error: (e, _) => const SizedBox(width: 36),
                        loading: () => const SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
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
                      onTap: () => notifier.removeInvite(p),
                    );
                  },
                ),
              ),
            ),

          const SizedBox(height: 16),

          // ── Confirm button ──────────────────────────────────────────
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: shadcn.Button(
                enabled: invitedUsers.isNotEmpty,
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                  size: shadcn.ButtonSize.large,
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
                child: Center(
                  child: Text(
                    editRoomId != null ? 'Save Invitees' : 'Confirm selection',
                  ).h4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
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
/// Shows the group avatar (fetched via [roomAvatarProvider]), name, and member
/// count inside a frosted-glass card. The trailing icon reflects whether any
/// of the group's members are currently in the invite list:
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

    // A group is considered "selected" only when every member is invited,
    // not merely when some members happen to overlap with the invite list.
    final allInvited =
        group.members.isNotEmpty &&
        group.members.every((m) {
          final key = m.matrixUserId ?? m.phoneNumber;
          return key != null && invitedIds.contains(key);
        });

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FrostedCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            asyncAvatar.when(
              data: (image) => shadcn.Avatar(
                initials: group.name.isNotEmpty
                    ? group.name[0].toUpperCase()
                    : '?',
                provider: image != null ? MemoryImage(image.data) : null,
                size: 40,
              ),
              error: (e, _) => shadcn.Avatar(
                initials: group.name.isNotEmpty
                    ? group.name[0].toUpperCase()
                    : '?',
                size: 40,
              ),
              loading: () => const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    style: const TextStyle(
                      color: Color(0xFF18191B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Color(0xFF18191B).withValues(alpha: 0.55),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onTap,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: allInvited
                    ? const Icon(
                        Icons.check_circle,
                        key: ValueKey('checked'),
                        color: Colors.green,
                      )
                    : Icon(
                        Icons.group_add_outlined,
                        key: const ValueKey('unchecked'),
                        color: Color(0xFF18191B).withValues(alpha: 0.7),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
