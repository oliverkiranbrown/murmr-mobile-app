import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/avatar_upload.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';

part 'group_actions.dart';

enum GroupType {
  personal,
  shared
}

/// Provides the current user's friend groups, derived from Matrix rooms of
/// type `coop.murmr.group` in which the current user is a joined member.
///
/// Rebuilds on every Matrix sync. Returns an empty list when there are no groups.
final groupsProvider =
    AsyncNotifierProvider.autoDispose<GroupsNotifier, List<FriendGroup>>(
      GroupsNotifier.new,
    );

/// Notifier for [groupsProvider].
///
/// Loads friend groups by scanning the Matrix client's room list for rooms
/// with type [_groupRoomType] and exposes actions to create, delete, and
/// modify groups.
class GroupsNotifier extends AsyncNotifier<List<FriendGroup>>
    with GroupActions {
  @override
  FutureOr<List<FriendGroup>> build() async {
    // Rebuild whenever the Matrix state changes (room create/join/leave events).
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final currentUserId = matrix.client.userID!;

    final groups = <FriendGroup>[];
    for (final room in matrix.client.rooms) {
      final type = room.getState('m.room.create')?.content['type'] as String?;
      if (type != relationshipRoomType) continue;
      // Only expose groups the current user has joined (i.e. groups they own).
      if (room.membership != Membership.join) continue;
      // Distinguish group rooms from 1-on-1 friendship rooms: group rooms carry
      // the (relationshipRoomType, groupStateEventType) state event; friendship
      // rooms do not.
      final membersState = room.getState(
        relationshipRoomType,
        groupStateEventType,
      );
      if (membersState == null) continue;
      groups.add(FriendGroup.fromRoom(room, currentUserId));
    }

    return groups;
  }

  /// Creates a new friend group room with [name], an optional [avatarImage],
  /// and the given [members].
  ///
  /// Creates a private `coop.murmr.group` Matrix room. This is for
  /// personal consumption only, so no need to send to other users.
  ///
  /// [name] is the display name for the group.
  /// [avatarImage] is the local image file to use as the group avatar, or null.
  /// [members] is the mixed list of Matrix and phone-only contacts to add.
  /// [GroupType] controls whether the group is shared with matrix mates or kept private
  /// 
  /// TODO: implement public friendship groups
  ///
  /// Throws [MatrixException] if room creation, any invite, or the state
  /// write fails.
  Future<void> createGroup(
    String name,
    String? description,
    XFile? avatarImage,
    List<MurmrProfile> members, {
    GroupType groupType = GroupType.personal,
  }) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    /// TODO: do we even need this, if the room is private?
    /// Members are stored in the state event.
    final matrixIds = members
        .where((m) => m.matrixUserId != null)
        .map((m) => m.matrixUserId!)
        .toList();

    for (final id in matrixIds) {
      if (id == matrix.client.userID) {
        throw ArgumentError('Cannot add current user to group members');
      }
    }

    final roomId = await matrix.client.createRoom(
      creationContent: {'type': relationshipRoomType},
      initialState: [
        StateEvent(
          type: relationshipRoomType,
          stateKey: groupStateEventType,
          content: {'members': murmrProfilesToJson(members), 'type': groupType.name},
        ),
      ],
      invite: groupType == GroupType.shared ? matrixIds : null,
      name: name,
      topic: description,
    );

    if (avatarImage != null) {
      // getRoomById is safe immediately after createRoom — the SDK adds the
      // room to the local cache before returning the room ID.
      final room = matrix.client.getRoomById(roomId);
      await room?.setAvatar(await xFileToMatrixFile(avatarImage));
    }

    ref.invalidateSelf();
  }
}
