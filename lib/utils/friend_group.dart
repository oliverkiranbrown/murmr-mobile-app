import 'package:matrix/matrix.dart';

/// Represents a named group of friends, backed by a `coop.murmr.group` Matrix room.
///
/// A [FriendGroup] is a lightweight snapshot of the room's state — room ID,
/// display name, optional avatar MXC URI, and the list of member [Profile]s
/// (excluding the current user). It is constructed via [FriendGroup.fromRoom]
/// and exposed by [groupsProvider].
class FriendGroup {
  /// The Matrix room ID backing this group.
  final String roomId;

  /// The display name of the group.
  final String name;

  /// The MXC URI of the group's avatar, or null if no avatar has been set.
  final Uri? avatarUrl;

  /// The group members, excluding the current user.
  ///
  /// Includes participants with [Membership.join] or [Membership.invite].
  final List<Profile> members;

  const FriendGroup({
    required this.roomId,
    required this.name,
    this.avatarUrl,
    required this.members,
  });

  /// Constructs a [FriendGroup] from a Matrix [Room] of type `coop.murmr.group`.
  ///
  /// [room] is the backing Matrix room.
  /// [currentUserId] is excluded from [members] so the group list shows only
  /// the invited friends, not the creator themselves.
  ///
  /// Returns a [FriendGroup] with members drawn from participants whose
  /// membership is [Membership.join] or [Membership.invite].
  factory FriendGroup.fromRoom(Room room, String currentUserId) {
    final participants = room.getParticipants([
      Membership.join,
      Membership.invite,
    ]);

    final members = participants
        .where((m) => m.id != currentUserId)
        .map(
          (m) => Profile(
            userId: m.id,
            displayName: m.displayName,
            avatarUrl: m.avatarUrl,
          ),
        )
        .toList();

    return FriendGroup(
      roomId: room.id,
      name: room.name,
      avatarUrl: room.avatar,
      members: members,
    );
  }
}
