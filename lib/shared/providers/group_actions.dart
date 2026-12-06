part of 'group_provider.dart';

// The write side of [groupsProvider] for a group that already exists: delete,
// change members, rename, replace the avatar. Split out so the notifier file
// keeps the read path ([GroupsNotifier.build]) and the create path.

/// Mutations that act on an existing group room.
///
/// Mixed into [GroupsNotifier] rather than declared on it, so the notifier file
/// keeps the read and create paths.
mixin GroupActions on AsyncNotifier<List<FriendGroup>> {
  /// Deletes the group identified by [roomId].
  ///
  /// Kicks all non-current-user members, then leaves and forgets the room so
  /// it no longer appears in any participant's room list.
  ///
  /// Throws [StateError] if [roomId] is not found in the local cache.
  /// Throws [MatrixException] if any kick, leave, or forget operation fails.
  Future<void> deleteGroup(String roomId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Group room $roomId not found');

    final members = room.getParticipants([Membership.join, Membership.invite]);
    for (final member in members) {
      if (member.id == matrix.client.userID) continue;
      await room.kick(member.id);
    }

    await room.leave();
    await room.forget();

    ref.invalidateSelf();
  }

  /// Adds [profile] to the group [roomId] by sending a Matrix invite.
  ///
  /// [roomId] is the group room to add the member to.
  /// [profile] is the friend to invite.
  ///
  /// Throws [StateError] if [roomId] is not found.
  /// Throws [MatrixException] if the invite fails.
  Future<void> updateMembers(String roomId, FriendGroup group) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    // Write to the same (type, stateKey) tuple used at creation.
    await matrix.client.setRoomStateWithKey(
      roomId,
      relationshipRoomType,
      groupStateEventType,
      {'members': murmrProfilesToJson(group.members)},
    );

    ref.invalidateSelf();
  }

  /// Removes the member identified by [userId] from the group [roomId] by
  /// kicking them.
  ///
  /// [roomId] is the group room to remove the member from.
  /// [userId] is the Matrix user ID of the member to kick.
  ///
  /// Throws [StateError] if [roomId] is not found.
  /// Throws [MatrixException] if the kick fails.
  Future<void> removeMember(String roomId, String userId) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Group room $roomId not found');

    await room.kick(userId);

    ref.invalidateSelf();
  }

  /// Renames the group [roomId] to [name].
  ///
  /// Sends an `m.room.name` state event with the new name.
  ///
  /// [roomId] is the group room to rename.
  /// [name] is the new display name.
  ///
  /// Throws [StateError] if [roomId] is not found.
  /// Throws [MatrixException] if the rename fails.
  Future<void> renameGroup(String roomId, String name) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Group room $roomId not found');

    await room.setName(name);

    ref.invalidateSelf();
  }

  /// Uploads [avatarImage] and sets it as the avatar for group [roomId].
  ///
  /// Uploads the image bytes to the Matrix media repository and writes the
  /// resulting MXC URI to the room's `m.room.avatar` state event.
  ///
  /// [roomId] is the group room to update.
  /// [avatarImage] is the local image file to upload.
  ///
  /// Throws [MatrixException] if the upload or state update fails.
  Future<void> updateAvatar(String roomId, XFile avatarImage) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) throw StateError('Group room $roomId not found');

    await room.setAvatar(await xFileToMatrixFile(avatarImage));

    ref.invalidateSelf();
  }
}
