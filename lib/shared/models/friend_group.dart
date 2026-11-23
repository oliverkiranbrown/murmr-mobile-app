import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';


/// Represents a named group of friends, backed by a `coop.murmr.relationship.group` Matrix room.
///
/// A [FriendGroup] is a lightweight snapshot of the room's state — room ID,
/// display name, optional avatar MXC URI and the list of Matrix member [Profile]s
/// (excluding the current user), stored in the [groupStateEventType] state event.
///
/// Constructed via [FriendGroup.fromRoom] and exposed by [groupsProvider].
class FriendGroup {
  /// The Matrix room ID backing this group.
  final String roomId;

  /// The display name of the group.
  final String name;

  /// Optional description of the group, stored in the room's topic field.
  final String? description;

  /// The MXC URI of the group's avatar, or null if no avatar has been set.
  final Uri? avatarUrl;

  /// All members of this group, excluding the current user.
  ///
  /// Unified list of [MurmrProfile] objects covering both Matrix participants
  /// ([Membership.join] or [Membership.invite]) and phone-only contacts stored
  /// in the [groupMembersStateEventType] state event.
  ///
  /// Use [MurmrProfile.matrixUserId] to distinguish Matrix members from
  /// phone-only entries (null for phone-only).
  final List<MurmrProfile> members;

  const FriendGroup({
    required this.roomId,
    required this.name,
    this.description,
    this.avatarUrl,
    required this.members,
  });

  /// Constructs a [FriendGroup] from a Matrix [Room] of type `coop.murmr.group`.
  ///
  /// [room] is the backing Matrix room.
  /// [currentUserId] is excluded from [members] so the group list shows only
  /// the invited friends, not the creator themselves.
  ///
  /// Returns a [FriendGroup] with [members] drawn from 
  /// the state event keyed by the tuple ([relationshipRoomType], [groupStateEventType])
  factory FriendGroup.fromRoom(Room room, String currentUserId) {
    
    final membersState = room.getState(
      relationshipRoomType,
      groupStateEventType
    );
    final members = murmrProfilesFromJson(membersState?.content['members']);

    return FriendGroup(
      roomId: room.id,
      name: room.name,
      description: room.topic,
      avatarUrl: room.avatar,
      members: members,
    );
  }

  FriendGroup copyWith({
    String? name,
    String? description,
    Uri? avatarUrl,
    List<MurmrProfile>? members,
  }) {
    return FriendGroup(
      roomId: roomId,
      name: name ?? this.name,
      description: description ?? this.description,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      members: members ?? this.members,
    );
  }
}