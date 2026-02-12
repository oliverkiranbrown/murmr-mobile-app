import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/utils/mxc_to_http.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import '../matrix/matrix_service.dart';
import 'package:image_picker/image_picker.dart';

/// Provide a single instance of MatrixService
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});

/// Listen to the stream to auto-updates


/// Grab user display name
/// TODO: Apply DRY and simplify code
final userDisplayNameProvider = 
  AsyncNotifierProvider<UserDisplayNameNotifier, String?>(UserDisplayNameNotifier.new);

class UserDisplayNameNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {

    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = matrix.client.userID;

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
    final userId = matrix.client.userID;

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
    final userId = matrix.client.userID;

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


  // /// Send a friendship request to this user
  // /// 
  // /// TODO: implement proper checks for banned users
  // FutureOr<String?> sendRequest() async {
    
  //   final matrix = await ref.read(matrixServiceProvider.future);
  //   final currentStatus = state.value;

  //   // If there's already a relationship, void
  //   if (currentStatus != null) {
  //     return null;
  //   }

  //   /// Allow a request if
  //   /// - no relationship
  //   /// - or previously left
  //   /// - but NOT banned
  //   if (
  //     currentStatus != Membership.ban
  //   ) {
  //     /// No chat and not blocked so allow friend request
  //     print("Creating a room for $userId");
  //     final roomId = await matrix.client.createRoom(
  //       invite: [userId],
  //       isDirect: true,
  //     );

  //     /// Update state to show requested
  //     //state = AsyncData(Membership.invite);
  //     /// Update linked providers
  //     ref.invalidate(outgoingRequestsProvider);
  //     //ref.invalidate(userRelationshipProvider);

  //     return roomId;
  //   }

  //   // blocked or already exists
  //   return null;
  // }

  // FutureOr<void> cancelRequest(Room room) async {
  //   room.leave();
  //   room.forget();

  //   ref.invalidate(outgoingRequestsProvider);
  // }


/// Make a class to provide the current state
class PendingRequest {
  final Room room;
  final User other;

  PendingRequest(this.room, this.other);
}

final outgoingRequestsProvider = 
  AsyncNotifierProvider<OutgoingRequestsNotifier, List<PendingRequest>>(
    OutgoingRequestsNotifier.new,
  );

class OutgoingRequestsNotifier extends AsyncNotifier<List<PendingRequest>> {

  @override
  FutureOr<List<PendingRequest>> build() async {

    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;
    print("There are ${rooms.length} rooms");

    final pending = <PendingRequest>[];
    for (final room in rooms) {
      /// TODO: investigate why direct chats didn't work here
      /// if (!room.isDirectChat) continue;
      // if (!room.isDirectChat) {
      //   print("Room ${room.id} is not a direct chat");
      // }
      final membs = await room.requestParticipants();
      for (final m in membs) {
        print("${m.displayName} is in room ${room.id}");
      }

      final members = await room.requestParticipants();

      // DM check
      if (members.length != 2) continue;

      final other = members.firstWhere(
        (m) => m.id != matrix.client.userID
      );

      if (other.membership == Membership.invite) {
        pending.add(PendingRequest(room, other));
        print("Other ${other.id} invired");
      }
    }
    return pending;
  }

  FutureOr<void> sendRequest(String userId) async {
    final matrix = await ref.watch(matrixServiceProvider.future);

    final id = await matrix.client.createRoom(
      invite: [userId],
      isDirect: true,
    );

    print("Made room $id");

    //matrix.client.oneShotSync();

    ref.invalidateSelf(asReload: true);
  }

  FutureOr<void> cancelRequest(PendingRequest req) async {
    await req.room.leave();
    await req.room.forget();

    ref.invalidateSelf(asReload: true);
  }
}

/// Check the relationship with just one user 
/// 
/// Will make use of the [UserStatus] enum
final userRelationshipProvider = 
  AsyncNotifierProvider.family<
    UserRelationshipNotifier,
    Membership?,
    String
  >(UserRelationshipNotifier.new);

class UserRelationshipNotifier extends AsyncNotifier<Membership?> {
  UserRelationshipNotifier(this.userId);
  final String userId;

  @override
  FutureOr<Membership?> build() async {
    /// Have these two users got a DM going already?
    /// TODO: investigate why direct chats aren't updating
    //final roomId = matrix.client.getDirectChatFromUserId(userId);
    final pendingRequests = ref.watch(outgoingRequestsProvider).value ?? [];
    //print(pendingRequests);
    print("These are all the pending requesrts: $pendingRequests");
    // Loop through the relationships, try to find a match
    for (final pendingRequest in pendingRequests) {
      if (pendingRequest.other.id == userId) {
        return pendingRequest.other.membership;
      }
    }
    /// TODO: implement other relationship types
    // no relationship
    return null;
  }
}