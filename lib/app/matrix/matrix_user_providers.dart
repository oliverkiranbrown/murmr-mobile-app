import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_core_providers.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_profile.dart';
import 'package:murmr_mobile_app/shared/avatar_upload.dart';

// Display names, profile photos, room avatars and directory search: the
// read-mostly profile surface the UI renders everywhere.

/// Provides the current user's display name, rebuilding on every Matrix sync.
final userDisplayNameProvider =
    AsyncNotifierProvider.autoDispose<UserDisplayNameNotifier, String?>(
      UserDisplayNameNotifier.new,
    );

class UserDisplayNameNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    if (userId == null) return null;

    /// Following: https://spec.matrix.org/v1.17/client-server-api/#get_matrixclientv3profileuseridkeyname
    final displayname = await matrix.client.getProfileField(
      userId,
      'displayname',
    );

    return Map.fromEntries(displayname.entries)['displayname'] as String?;
  }

  /// Method to update display name (accessed in settings UI)
  Future<void> set(String? displayname) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    if (userId == null) {
      state = AsyncError(StateError('No user id'), StackTrace.current);
      return;
    }

    await matrix.client.setProfileField(userId, 'displayname', {
      'displayname': displayname,
    });

    state = AsyncData(displayname);
  }
}

/// Provides the current user's profile photo, served from the local file
/// cache when available (see [fetchUserAvatarContent]).
///
/// See also [profilePhotoProvider] for the equivalent provider for any user.
final userProfilePhotoProvider =
    AsyncNotifierProvider.autoDispose<UserProfilePhotoNotifier, FileResponse?>(
      UserProfilePhotoNotifier.new,
    );

class UserProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  @override
  FutureOr<FileResponse?> build() async {
    final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    if (userId == null) return null;

    // Only refetch when this user's profile actually changes, not on every
    // sync tick.
    ref.watch(userProfileUpdateProvider(userId));

    return fetchUserAvatarContent(matrix.client, userId);
  }

  /// Updates the current user's profile photo.
  ///
  /// Wraps [image] in a [MatrixFile] (for automatic MIME-type detection from
  /// the filename) then delegates to [Client.setAvatar], which handles the
  /// upload and profile update in a single SDK call. Updates local state
  /// immediately so the UI reflects the change without waiting for the next sync.
  ///
  /// Also marks the local profile cache as outdated and pre-warms the file
  /// cache with the bytes already in hand, so other screens/providers
  /// showing this user's avatar pick up the change immediately rather than
  /// waiting on the profile cache's 1-day TTL or a relevant sync event.
  ///
  /// For room avatars, use [uploadAvatarFile] from `utils/avatar_upload.dart`
  /// instead — it performs the same [MatrixFile]-based upload but returns the
  /// MXC URI so the caller can set `m.room.avatar` via
  /// [Client.setRoomStateWithKey].
  ///
  /// Throws [MatrixException] if the upload or profile update fails.
  Future<void> set(XFile image) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = matrix.client.userID;
    final matrixFile = await xFileToMatrixFile(image);
    await matrix.client.setAvatar(matrixFile);

    if (userId != null) {
      /// Amazing that SDK supports this functionality - so nice.
      await matrix.client.database.markUserProfileAsOutdated(userId);
      final field = await matrix.client.getProfileField(userId, 'avatar_url');
      final newUrl = Map.fromEntries(field.entries)['avatar_url'] as String?;
      if (newUrl != null) {
        await matrix.client.database.storeFile(
          Uri.parse(newUrl),
          matrixFile.bytes,
          DateTime.now().millisecondsSinceEpoch,
        );
      }
    }

    state = AsyncData(
      FileResponse(contentType: image.mimeType, data: matrixFile.bytes),
    );
  }
}
