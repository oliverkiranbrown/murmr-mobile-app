import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/providers/auth_provider.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:hudl_mobile_app/utils/mxc_to_http.dart';
import 'package:hudl_mobile_app/utils/profile_id_map.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import '../matrix/matrix_service.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/user_status.dart';

/// Provide a single instance of MatrixService
//final matrixServiceProvider = FutureProvider.autoDispose<MatrixService>((ref) async {
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});

// could use this all over the place instead. 
final matrixClientProvider = Provider<Client>((ref) {
  final matrix = ref.watch(matrixServiceProvider).value!;
  return matrix.client;
});

// the init tools require an async so doubt this can be direct?
// final matrixServiceProvider = Provider<MatrixService>((ref) {
//   final service = MatrixService();
//   service.init();
// });

/// Listen to the stream to catch any updates, reflect this in state.
/// Every time Matrix syncs, notify riverpod
//final matrixSyncProvider = StreamProvider.autoDispose<SyncUpdate>((ref) async* {
final matrixSyncProvider = StreamProvider.autoDispose<SyncUpdate>((ref) async* {

  final authState = await ref.watch(authStateProvider.future);

  if (authState != AuthState.authenticated) {
    throw StateError('Trying to sync when authenticated');
  }

  final matrix = await ref.watch(matrixServiceProvider.future);
  yield* matrix.client.onSync.stream;
});

/// Grab user display name
/// TODO: Apply DRY and simplify code
final userDisplayNameProvider = 
  AsyncNotifierProvider.autoDispose<UserDisplayNameNotifier, String?>(UserDisplayNameNotifier.new);

class UserDisplayNameNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {

    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    if (userId == null) return null;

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
  AsyncNotifierProvider.autoDispose<UserProfilePhotoNotifier, FileResponse?>(UserProfilePhotoNotifier.new);

class UserProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  @override
  FutureOr<FileResponse?> build() async {

    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);
    
    final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = matrix.client.userID;

    //matrix.client.inviteBy3PID(roomId, body)

    if (userId == null) return null;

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

    /// test for phones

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

    final matrix = await ref.watch(matrixServiceProvider.future);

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

    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);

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

    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);
    
    final matrix = await ref.watch(matrixServiceProvider.future);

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

    /// grab the latest copy of matrix state from stream
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);

    //if (userId == null) return null;
    
    /// This API takes from cache so won't update immediately after a change
    final profile = await matrix.client.getProfileFromUserId(userId);
    
    return profile;
  }
}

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

    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    print('There are ${rooms.length} rooms');

    final pending = <PendingRequest>[];
    for (final room in rooms) {
      /// TODO: investigate why direct chats didn't work here
      /// if (!room.isDirectChat) continue;
      // if (!room.isDirectChat) {
      //   print("Room ${room.id} is not a direct chat");
      // }
      
      // final members = await room.requestParticipants(
      //   [Membership.join, Membership.invite, Membership.knock], 
      //   false, 
      //   true
      // );
      final members = room.getParticipants();

      // DM check
      if (members.length != 2) continue;

      final other = members.firstWhere(
        (m) => m.id != matrix.client.userID
      );

      print('User ${other.id}in room: ${other.membership}');

      //if (other.membership == Membership.invite || other.membership == Membership.join) {
      if (other.membership == Membership.invite) {
        pending.add(PendingRequest(room, other));
      }
    }
    
    return pending;
  }

  FutureOr<void> sendRequest(String userId) async {
    /// TODO: should we add some check to see if a room already exi

    final matrix = await ref.watch(matrixServiceProvider.future);

    print(matrix.client);
    // client is null here

    final id = await matrix.client.createRoom(
      invite: [userId],
      isDirect: true,
    );

    ref.invalidateSelf(asReload: true);
    ref.invalidate(userRelationshipProvider);

    print(id);
  }

  FutureOr<void> cancelRequest(PendingRequest req) async {
    await req.room.leave();
    await req.room.forget();

    ref.invalidateSelf(asReload: true);
    ref.invalidate(userRelationshipProvider);
  }

  FutureOr<void> cancelUserRequest(String userId) async {

    // Sync to the latest changes in state
    ref.watch(matrixSyncProvider);
    
    final matrix = await ref.watch(matrixServiceProvider.future);
    //final rooms = matrix.client.rooms;
    /// Make a copy of the rooms so you don't mutate something  
    /// you're streaming the state of 
    final rooms = List<Room>.from(matrix.client.rooms);

    for (final room in rooms) {
      // final members = await room.requestParticipants(
      //   [Membership.join, Membership.invite, Membership.knock], 
      //   false, 
      //   true
      // );
      final members = room.getParticipants();

      if (members.length != 2) continue;

      final other = members.firstWhere(
        (m) => m.id != matrix.client.userID,
      );

      if (other.id == userId) {
        await room.leave();
        await room.forget();

        ref.invalidateSelf(asReload: true);
        ref.invalidate(userRelationshipProvider);
        
        return; // stop once found
      }
    }
  }
}

final userRelationshipProvider = 
  AsyncNotifierProvider.autoDispose.family<
    UserRelationshipNotifier, 
    FriendshipStatus, 
    String
  >(UserRelationshipNotifier.new);

class UserRelationshipNotifier extends AsyncNotifier<FriendshipStatus> {
  UserRelationshipNotifier(this.userId);
  final String userId;

  @override
  FutureOr<FriendshipStatus> build() async {
    
    /// grab the latest copy of matrix state from stream
    // This sync also traps in a loop because [requestParticipants triggers a rebuild]
    // try to remove and see what happens - no rebuild on request particiipatns good
    ref.watch(matrixSyncProvider); // this sync seems to mean it updates straight away
    final matrix = await ref.watch(matrixServiceProvider.future);
    //print(matrix.client.toString());
    final rooms = matrix.client.rooms;
    print("There are ${rooms.length} rooms");

    for (final room in rooms) {

      final members = room.getParticipants();
      
      if (members.length != 2) continue;

      print("In room ${room.id}, there are ${members.length} members");
      for (final m in members) {
        print("Member ${m.id} has membership ${m.membership} in this room");
      }
      
      /// What's the other user's membership status?
      final other = members.firstWhere(
        (m) => m.id != matrix.client.userID
      );

      print("The membership of ${other.id} is ${other.membership}");

      /// Found the other user in the room
      if (other.id == userId) {
        //return other.membership;

        /// Store the user relationships
        final userMembership = members.firstWhere(
          (m) => m.id == matrix.client.userID
        ).membership;
        final otherMembership = other.membership;

        /// --- Case 1: Sent out request, waiting for response ---
        if (
          userMembership == Membership.join && 
          otherMembership == Membership.invite
        ) {
          /// UI should enable user to cancel request
          return FriendshipStatus.sentRequestAwaitingResponse;
        }

        /// --- Case 2: Other user has make a friendship request ---
        else if (
          userMembership == Membership.invite &&
          otherMembership == Membership.join
        ) {
          /// UI should allow user to accept friend request
          return FriendshipStatus.recievedRequestCanRespond;
        }

        /// Case 3: Both mates
        else if (
          userMembership == Membership.join &&
          otherMembership == Membership.join
        ) {
          /// UI should allow user to unfriend :(
          return FriendshipStatus.friends;
        }

        /// Case 4: User has been banned by other user
        else if (
          /// TODO: Think through conditions
          userMembership == Membership.ban
        ) {
          /// UI shouldn't display banned
          /// TODO: Think through how to use. Maybe can't see?
          return FriendshipStatus.userIsBanned;
        }

        /// Case 5: User has been banned by other user
        else if (
          otherMembership == Membership.ban
        ) {
          /// UI should allow user to unban user
          return FriendshipStatus.hasBannedUser;
        }

        /// If no relationships, then unknown
        else {
          /// TODO: Is this neccessary?
          /// Check other user hasn't banned this user
          if (otherMembership != Membership.ban) {
            return FriendshipStatus.noRelationship;
          }
          else {
            throw StateError('Error in Relationship type');
          }
        }
      }
    }

    /// If no state found
    return FriendshipStatus.noRelationship;
  }

  Future<void> sendRequest() async {

    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    //final matrix = await ref.read(matrixServiceProvider.future);

    await matrix.client.createRoom(
      invite: [userId],
      isDirect: true
    );

    /// No need to invalidate, matrix sync handles this
    ref.invalidateSelf(asReload: true);
    
  }

  Future<void> acceptRequest(String userId) async {
    
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final members = room.getParticipants();
      if (members.length != 2) continue;
      final other = members.firstWhere(
        (m) => m.id != matrix.client.userID
      );
      if (other.id == userId) {

        final user = members.firstWhere(
          (m) => m.id == matrix.client.userID
        );

        print('Trying to accept request in room ${room.id}');

        // check room is requested
        if (
          user.membership == Membership.invite &&
          other.membership == Membership.join
        ) {
          /// Accept room invite
          room.join();
          room.sendTextEvent("Friendship started between ${user.id} and ${other.id}");
          ref.invalidateSelf();
        }
        else {
          throw StateError('Not a valid room');
        }
      }
    }
  }

  /// Used in context of unfriending and canceling a req
  /// TODO: better terminology once fixed. 
  Future<void> cancelUserRequest(String userId) async {

    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final members = room.getParticipants();
      if (members.length != 2) continue;

      final other = members.firstWhere(
        (m) => m.id != matrix.client.userID,
      );

      if (other.id == userId) {
        await room.leave();
        await room.forget();

        ref.invalidateSelf(asReload: true);
        ref.invalidate(userRelationshipProvider);
        
        return; // stop once found
      }
    }
  }
}



class MurmrEventNotifier extends AsyncNotifier<MurmrEvent> {
  MurmrEventNotifier(this.event);
  final MurmrEvent event;

  @override
  FutureOr<MurmrEvent> build() {
    // TODO: implement build
    return event;
  }

  Future<void> sendEvent(MurmrEvent event) async {

    final matrix = await ref.watch(matrixServiceProvider.future);

    /// --- Build the list of invitees ---
    final invitees = profileToIds(event.invitedUsers);

    /// NOTE: From the spec
    /// 
    /// In order to prevent formatting abuse in room topics, clients SHOULD 
    /// limit the length of topics during both entry and display, for instance, 
    /// by capping the number of displayed lines. Additionally, clients SHOULD 
    /// ignore things like headings and enumerations (or format them as regular text).

    await matrix.client.createRoom(
      invite: invitees,
      name: event.title,
      topic: event.description,
      /// Dump event JSON into room state event
      initialState: [
        StateEvent(
          content: event.toJson(), 
          stateKey: "",
          type: "coop.murmr.event"
        )
      ],
      /// Differentation for murmr events
      // creationContent: {
      //   "type": "coop.murmr.event"
      // },
    );
  }

  Future<List<MurmrEvent>> grabEvents() async {

    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <MurmrEvent>[];

    final rooms = matrix.client.rooms;

    /// --- Search through rooms ---
    for (final room in rooms) {


      if (room.isDirectChat) continue;

      /// Now parse the room into a Murmr Event
      final state = room.getState("coop.murmr.event");
      if (state == null) continue;

      events.add(MurmrEvent.fromRoom(room));

    }

    return events;
  }
}