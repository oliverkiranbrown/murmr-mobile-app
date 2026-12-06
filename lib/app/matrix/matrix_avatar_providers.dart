import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_core_providers.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_profile.dart';

// Avatars and the user directory: every provider that answers "what does
// this user or room look like", as opposed to the current user's own
// display name and photo in matrix_user_providers.dart.

/// Ability to search through user directory
///
/// Following Riverpod's example putting an arg in a provider
/// https://riverpod.dev/docs/concepts2/family
final directorySearchProvider = AsyncNotifierProvider.autoDispose
    .family<DirectorySearchNotifier, List<Profile>, String>(
      DirectorySearchNotifier.new,
    );

class DirectorySearchNotifier extends AsyncNotifier<List<Profile>> {
  // Initalise the query values to use
  DirectorySearchNotifier(this.query);
  final String query;

  @override
  Future<List<Profile>> build() async {
    if (query.isEmpty) return [];

    final matrix = await ref.watch(matrixServiceProvider.future);

    final result = await matrix.client.searchUserDirectory(query, limit: 20);

    return result.results;
  }
}

/// Provides the profile photo for any [userId], served from the local file
/// cache when available (see [fetchUserAvatarContent]).
final profilePhotoProvider = AsyncNotifierProvider.autoDispose
    .family<ProfilePhotoNotifier, FileResponse?, String?>(
      ProfilePhotoNotifier.new,
    );

class ProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  ProfilePhotoNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {
    final matrix = await ref.watch(matrixServiceProvider.future);

    final userId = this.userId;
    if (userId == null) return null;

    // Only refetch when this user's profile actually changes, not on every
    // sync tick.
    ref.watch(userProfileUpdateProvider(userId));

    return fetchUserAvatarContent(matrix.client, userId);
  }
}

/// Provides a 40×40 thumbnail of the profile photo for any [userId], served
/// from the local file cache when available (see [fetchUserAvatarThumbnail]).
final profileThumbnailProvider = AsyncNotifierProvider.autoDispose
    .family<ProfileThumbnailNotifier, FileResponse?, String?>(
      ProfileThumbnailNotifier.new,
    );

class ProfileThumbnailNotifier extends AsyncNotifier<FileResponse?> {
  ProfileThumbnailNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {
    final matrix = await ref.watch(matrixServiceProvider.future);

    final userId = this.userId;
    if (userId == null) return null;

    // Only refetch when this user's profile actually changes, not on every
    // sync tick.
    ref.watch(userProfileUpdateProvider(userId));

    return fetchUserAvatarThumbnail(matrix.client, userId, 40, 40);
  }
}

/// Provides a 50×50 thumbnail of the avatar for a Matrix room [roomId],
/// served from the local file cache when available (see
/// [fetchRoomAvatarThumbnail]). The avatar URL itself comes from the room's
/// already-synced local state ([Room.avatar]), so changes via
/// [Room.setAvatar] are reflected as soon as that state syncs.
///
/// Returns null while loading or if the room has no avatar.
///
/// See also [profileThumbnailProvider] for the equivalent per-user provider.
final roomAvatarProvider = AsyncNotifierProvider.autoDispose
    .family<RoomAvatarNotifier, FileResponse?, String>(RoomAvatarNotifier.new);

/// Notifier for [roomAvatarProvider].
class RoomAvatarNotifier extends AsyncNotifier<FileResponse?> {
  RoomAvatarNotifier(this.roomId);
  final String roomId;

  @override
  FutureOr<FileResponse?> build() async {
    // No cheap per-room "did the avatar change" signal exists, so this still
    // rebuilds on every sync tick — but Room.avatar is a free local read, so
    // that's no longer the expensive part.
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) return null;

    return fetchRoomAvatarThumbnail(room, 50, 50);
  }
}

/// Provides the full [Profile] for any [userId] from the local Matrix cache.
final profileProvider = AsyncNotifierProvider.autoDispose
    .family<ProfileNotifier, Profile, String>(ProfileNotifier.new);

class ProfileNotifier extends AsyncNotifier<Profile> {
  ProfileNotifier(this.userId);
  final String userId;

  @override
  FutureOr<Profile> build() async {
    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);

    //if (userId == null) return null;

    /// This API takes from cache so won't update immediately after a change
    final profile = await matrix.client.getProfileFromUserId(userId);

    return profile;
  }
}
