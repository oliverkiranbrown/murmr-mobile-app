import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/group_invite_tile.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/invite_friends_header.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/selected_invitees_list.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:murmr_mobile_app/shared/providers/group_provider.dart';
import 'package:murmr_mobile_app/shared/ui/friend_picker_list.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Step of the event creation/edit flow that lets the user invite friends.
///
/// Layout:
///   1. **Groups** section — tapping a row expands it to list its members
///      ([GroupInviteTile]); its trailing icon calls
///      [EventDraftNotifier.toggleInviteGroup] to add all members if none are
///      invited, or remove them all if any are.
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
          const InviteFriendsHeader(),

          // ── Groups section ────────────────────────────────────────────────────────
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
                      (group) => GroupInviteTile(
                        group: group,
                        invitedIds: invitedIds,
                        onToggle: () => notifier.toggleInviteGroup(group),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ── Friends section ────────────────────────────────────────────────────────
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 40,
                        color: Color(0xFF18191B).withValues(alpha: 0.3),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Could not load contacts',
                        style: TextStyle(
                          color: Color(0xFF18191B).withValues(alpha: 0.6),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Divider(color: Color(0xFF18191B).withValues(alpha: 0.2)),
          const SizedBox(height: 12),

          SelectedInviteesList(
            invitedUsers: invitedUsers,
            onRemove: notifier.removeInvite,
          ),

          const SizedBox(height: 16),

          // ── Confirm button ───────────────────────────────────────────────────────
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
