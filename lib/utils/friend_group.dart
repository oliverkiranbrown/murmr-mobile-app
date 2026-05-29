import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:matrix/matrix.dart';

/// State event type used to persist phone-only group members.
///
/// Written as a single state event with an empty state key; content is
/// `{ "members": [ ...MurmrProfile JSON... ] }`.
const groupPhoneStateEventType = 'coop.murmr.group.phone_members';

/// Represents a named group of friends, backed by a `coop.murmr.group` Matrix room.
///
/// A [FriendGroup] is a lightweight snapshot of the room's state — room ID,
/// display name, optional avatar MXC URI, the list of Matrix member [Profile]s
/// (excluding the current user), and any phone-only [MurmrProfile]s stored in
/// the [groupPhoneStateEventType] state event.
///
/// Constructed via [FriendGroup.fromRoom] and exposed by [groupsProvider].
class FriendGroup {
  /// The Matrix room ID backing this group.
  final String roomId;

  /// The display name of the group.
  final String name;

  /// The MXC URI of the group's avatar, or null if no avatar has been set.
  final Uri? avatarUrl;

  /// All members of this group, excluding the current user.
  ///
  /// Unified list of [MurmrProfile] objects covering both Matrix participants
  /// ([Membership.join] or [Membership.invite]) and phone-only contacts stored
  /// in the [groupPhoneStateEventType] state event.
  ///
  /// Use [MurmrProfile.matrixUserId] to distinguish Matrix members from
  /// phone-only entries (null for phone-only).
  final List<MurmrProfile> members;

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
  /// Returns a [FriendGroup] with [members] drawn from joined/invited Matrix
  /// participants and [phoneMembers] read from the [groupPhoneStateEventType]
  /// state event.
  factory FriendGroup.fromRoom(Room room, String currentUserId) {
    final participants = room.getParticipants([
      Membership.join,
      Membership.invite,
    ]);

    // Convert each Matrix participant to a MurmrProfile, skipping the current
    // user and any memberships that fromRoomMember can't map (ban, knock, etc).
    final matrixMembers = participants
        .where((m) => m.id != currentUserId)
        .map((m) => MurmrIdentity.fromRoomMember(m))
        .whereType<MurmrIdentity>()
        .map((identity) => MurmrProfile(identities: [identity]))
        .toList();

    final phoneState = room.getState(groupPhoneStateEventType, '');
    final phoneMembers = murmrProfilesFromJson(phoneState?.content['members']);
    print('phone members for group ${room.id}: $phoneMembers');

    return FriendGroup(
      roomId: room.id,
      name: room.name,
      avatarUrl: room.avatar,
      members: [...matrixMembers, ...phoneMembers],
    );
  }
}
