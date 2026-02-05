import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/providers/auth_provider.dart';
import 'package:hudl_mobile_app/utils/mxc_to_http.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import '../matrix/matrix_service.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/user_status.dart';

/// Provide a single instance of MatrixService
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});

/// Grab user display name
/// TODO: Apply DRY and simplify code
final userDisplayNameProvider = 
  AsyncNotifierProvider<UserDisplayNameNotifier, String?>(UserDisplayNameNotifier.new);

class UserDisplayNameNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {

    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = ref.read(userIdProvider);

    if (userId == null) {
      throw StateError('User ID not found');
    }

    /// Following: https://spec.matrix.org/v1.17/client-server-api/#get_matrixclientv3profileuseridkeyname
    final displayname = await matrix.client.getProfileField(userId, 'displayname');

    return Map.fromEntries(displayname.entries)['displayname'] as String?;
  }

  /// Method to update display name (accessed in settings UI)
  Future<void> set(String? displayname) async {

    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = ref.read(userIdProvider);

    if (userId == null) {
      state = AsyncError(StateError('No user id'), StackTrace.current);
      return;
    }

    await matrix.client.setProfileField(
      userId, 
      'displayname',
      {
        'displayname': displayname
      }
    );

    state = AsyncData(displayname);
  }
}

/// Method to grab user profile
/// 
/// Slightly redundant, have a general [profilePhotoProvider]
/// However, this accesses Synapse directly, without cache allowing
/// for immediate updates.
/// TODO: Refactor this to follow DRY
final userProfilePhotoProvider =
  AsyncNotifierProvider<UserProfilePhotoNotifier, FileResponse?>(UserProfilePhotoNotifier.new);

class UserProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  @override
  FutureOr<FileResponse?> build() async {
    
    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = ref.read(userIdProvider);

    if (userId == null) {
      throw StateError('User ID not found');
    }

    /// This API call hits server directly rather than cache, getting the latest change instantly
    /// Following: https://spec.matrix.org/v1.17/client-server-api/#get_matrixclientv3profileuseridkeyname 
    final avatarUrl = await matrix.client.getProfileField(
      userId, 'avatar_url'
    );

    /// Unpack Map<String, Object?> structure
    final uri = Map.fromEntries(avatarUrl.entries)['avatar_url'] as String?;

    if (uri == null) {
      return null;
    }

    /// grab media id from uri
    final [serverName, mediaId] = mxcToHttp(uri);

    /// Get the FileResponse from the API to view the result
    final fileResponse = await matrix.client.getContent(serverName, mediaId);
    
    return fileResponse;
  }

  /// Method to update the profile photo (accessed in settings UI)
  Future<void> set(XFile image) async {

    final bytes = await image.readAsBytes();

    final matrixFile = MatrixFile(
      bytes: bytes, 
      name: image.name
    );

    final matrix = await ref.read(matrixServiceProvider.future);

    await matrix.client.setAvatar(matrixFile);

    state = AsyncData(FileResponse(
      contentType: image.mimeType,
      data: bytes
    )); 
  }
}




/// Ability to search through user directory
/// 
/// Following Riverpod's example putting an arg in a provider
/// https://riverpod.dev/docs/concepts2/family 
final directorySearchProvider = 
  AsyncNotifierProvider.autoDispose.family<
    DirectorySearchNotifier,
    List<Profile>,
    String
  >(DirectorySearchNotifier.new,);
class DirectorySearchNotifier extends AsyncNotifier<List<Profile>> {
  // Initalise the query values to use
  DirectorySearchNotifier(this.query);
  final String query;

  @override
  Future<List<Profile>> build() async {
    if (query.isEmpty) return [];

    final matrix = await ref.read(matrixServiceProvider.future);

    final result = await matrix.client.searchUserDirectory(
      query,
      limit: 20
    );

    return result.results;
  }
}

/// TODO: Refactor this to follow DRY
final profilePhotoProvider = 
  AsyncNotifierProvider.autoDispose.family<
    ProfilePhotoNotifier,
    FileResponse?,
    String?
  >(ProfilePhotoNotifier.new);

class ProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  ProfilePhotoNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {

    final matrix = await ref.read(matrixServiceProvider.future);

    if (userId == null) return null;
    
    /// This API takes from cache so won't update immediately after a change
    final profile = await matrix.client.getUserProfile(userId!);
    final avatarUrl = profile.avatarUrl;

    if (avatarUrl == null) return null;

    /// grab media id from uri
    final [serverName, mediaId] = mxcToHttp(avatarUrl.toString());

    /// Get the FileResponse from the API to view the result
    final fileResponse = await matrix.client.getContent(serverName, mediaId);
    
    return fileResponse;
  }
}

/// TODO: Refactor this to follow DRY
final profileThumbnailProvider = 
  AsyncNotifierProvider.autoDispose.family<
    ProfileThumbnaillNotifier,
    FileResponse?,
    String?
  >(ProfileThumbnaillNotifier.new);

class ProfileThumbnaillNotifier extends AsyncNotifier<FileResponse?> {
  ProfileThumbnaillNotifier(this.userId);
  final String? userId;

  @override
  FutureOr<FileResponse?> build() async {
    
    final matrix = await ref.read(matrixServiceProvider.future);

    if (userId == null) return null;

    final avatarUrl = await matrix.client.getProfileField(
      userId!, 'avatar_url'
    );

    /// Unpack Map<String, Object?> structure
    final uri = Map.fromEntries(avatarUrl.entries)['avatar_url'] as String?;

    if (uri == null) {
      return null;
    }

    /// grab media id from uri
    final [serverName, mediaId] = mxcToHttp(uri);

    int width = 40;
    int height = 40;

    final fileResponse = matrix.client.getContentThumbnail(serverName, mediaId, width, height);

    return fileResponse;
  }
}

/// TODO: Refactor this to follow DRY
final profileProvider = 
  AsyncNotifierProvider.autoDispose.family<
    ProfileNotifier,
    Profile,
    String
  >(ProfileNotifier.new);

class ProfileNotifier extends AsyncNotifier<Profile> {
  ProfileNotifier(this.userId);
  final String userId;

  @override
  FutureOr<Profile> build() async {

    final matrix = await ref.read(matrixServiceProvider.future);

    //if (userId == null) return null;
    
    /// This API takes from cache so won't update immediately after a change
    final profile = await matrix.client.getProfileFromUserId(userId);
    
    return profile;
  }
}

/// Check the status of one user with another
/// 
/// Will make use of the [UserStatus] enum
final userRelationshipProvider = 
  AsyncNotifierProvider.family<
    UserRelationshipNotifier,
    UserStatus,
    String
  >(UserRelationshipNotifier.new);

class UserRelationshipNotifier extends AsyncNotifier<UserStatus> {
  UserRelationshipNotifier(this.userId);
  final String userId;

  @override
  FutureOr<UserStatus> build() async {
    
    final matrix = await ref.watch(matrixServiceProvider.future);

    /// Have these two users got a DM going already?
    final roomId = matrix.client.getDirectChatFromUserId(userId);
    
    if (roomId == null) {
      /// TODO: Add a check for whether the user is pending an invite
      /// Return [UserStatus.requested]
      return UserStatus.uncontacted;
    }

    /// Since room does exist, see if users are blocked
    /// final room = matrix.client.getRoomById(roomId);

    /// TODO: implement some check to see if the user is banned or not
    /// If the user is banned, return [UserStatus.banned]
    
    /// User is not uncontacted, requested or banned
    return UserStatus.friends;
  }

  /// Send a friendship request to this user
  /// 
  /// TODO: implement proper checks for banned users
  FutureOr<String?> sendRequest() async {
    
    final matrix = await ref.read(matrixServiceProvider.future);

    final currentStatus = state.value!;

    if (
      currentStatus == UserStatus.uncontacted && 
      currentStatus != UserStatus.blocked
    ) {
      /// No chat and not blocked so allow friend request
      final roomId = await matrix.client.createRoom(
        invite: [userId],
        isDirect: true,
      );

      /// Update state to show requested
      state = AsyncData(UserStatus.requested);

      return roomId;
    } else {
      /// If already mates, sends the known room Id
      /// TODO: come up with better logic
      /// This is a function to make a friend request,
      /// not check on pre-existing friends?
      return matrix.client.getDirectChatFromUserId(userId);
    }
  }
}