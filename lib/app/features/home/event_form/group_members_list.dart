import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';

/// The expanded body of a group row in the invite step.
///
/// Renders a separator followed by one line per [members] entry, ticking
/// anyone already in the invite list so the organiser can see at a glance who
/// a group will add (issue #67). Shows an empty-state line for a group with no
/// members.
class GroupMembersList extends StatelessWidget {
  /// Creates a [GroupMembersList].
  ///
  /// [members] — the group's members, rendered in the order given.
  /// [invitedIds] — selection keys (`matrixUserId ?? phoneNumber`) currently
  ///   invited; a member is ticked when their Matrix user ID is in this set.
  const GroupMembersList({
    super.key,
    required this.members,
    required this.invitedIds,
  });

  /// The group's members, in display order.
  final List<MurmrProfile> members;

  /// Selection keys of the profiles currently invited to the event.
  final Set<String> invitedIds;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Divider(
          height: 1,
          color: const Color(0xFF18191B).withValues(alpha: 0.12),
        ),
        const SizedBox(height: 6),
        if (members.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No members in this group yet',
              style: TextStyle(
                color: const Color(0xFF18191B).withValues(alpha: 0.45),
                fontSize: 13,
              ),
            ),
          )
        else
          for (final member in members)
            _MemberRow(
              name: member.displayName,
              isInvited:
                  member.matrixUserId != null &&
                  invitedIds.contains(member.matrixUserId),
            ),
      ],
    );
  }
}

/// One member line inside a [GroupMembersList].
///
/// [name] — the member's display name.
/// [isInvited] — whether that member is already invited, shown as a tick.
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.name, required this.isInvited});

  final String name;
  final bool isInvited;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            Icons.person_outline,
            size: 16,
            color: const Color(0xFF18191B).withValues(alpha: 0.4),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF18191B), fontSize: 13),
            ),
          ),
          if (isInvited) const Icon(Icons.check, size: 14, color: Colors.green),
        ],
      ),
    );
  }
}
