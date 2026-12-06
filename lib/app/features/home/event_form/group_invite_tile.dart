import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/group_members_list.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';

/// A single expandable group row in the invite step's GROUPS section.
///
/// Tapping the row expands it in place and lists the group's
/// [FriendGroup.members] by name (issue #67). Previously the only tappable
/// target was the small trailing icon, so there was no way to see who a group
/// actually contained before inviting them.
///
/// The trailing icon toggles the whole group *without* expanding, so bulk
/// invite/deselect stays a single tap:
///   - **all members invited** → green [Icons.check_circle] (tapping removes them)
///   - **otherwise** → [Icons.group_add_outlined] (tapping adds the missing ones)
class GroupInviteTile extends HookConsumerWidget {
  /// Creates a [GroupInviteTile].
  ///
  /// [group] — the group to display; its members are revealed on expansion.
  /// [invitedIds] — selection keys (`matrixUserId ?? phoneNumber`) currently in
  ///   the invite list; drives the check-mark state and the per-member ticks.
  /// [onToggle] — called when the trailing icon is tapped, to invite or
  ///   uninvite the whole group.
  const GroupInviteTile({
    super.key,
    required this.group,
    required this.invitedIds,
    required this.onToggle,
  });

  /// The group this row represents.
  final FriendGroup group;

  /// Selection keys of the profiles currently invited to the event.
  final Set<String> invitedIds;

  /// Invites/uninvites every member of [group].
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expanded = useState(false);
    final memberCount = group.members.length;
    final subtitle = memberCount == 1 ? '1 member' : '$memberCount members';
    final asyncAvatar = ref.watch(roomAvatarProvider(group.roomId));

    // A group is "selected" only when every member is invited, not merely when
    // some members happen to overlap with the invite list.
    final allInvited =
        group.members.isNotEmpty &&
        group.members.every((m) {
          final key = m.matrixUserId ?? m.phoneNumber;
          return key != null && invitedIds.contains(key);
        });

    void toggleExpanded() => expanded.value = !expanded.value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FrostedCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // The avatar/name block is the expand target so the row (minus
                // the toggle icon) behaves like a dropdown header.
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: toggleExpanded,
                    child: Row(
                      children: [
                        CachedAvatar(
                          photo: asyncAvatar,
                          initials: group.name.isNotEmpty
                              ? group.name[0].toUpperCase()
                              : '?',
                          size: 40,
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
                                  color: const Color(
                                    0xFF18191B,
                                  ).withValues(alpha: 0.55),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedRotation(
                          turns: expanded.value ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.expand_more,
                            size: 20,
                            color: const Color(
                              0xFF18191B,
                            ).withValues(alpha: 0.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onToggle,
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
                            color: const Color(
                              0xFF18191B,
                            ).withValues(alpha: 0.7),
                          ),
                  ),
                ),
              ],
            ),
            if (expanded.value)
              GroupMembersList(members: group.members, invitedIds: invitedIds),
          ],
        ),
      ),
    );
  }
}
