

import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
import 'package:matrix/matrix.dart';

final relationshipProvider = 
  AsyncNotifierProvider.family<
    RelationshipNotifier, 
    FriendshipStatus, 
    String
  >(RelationshipNotifier.new);

class RelationshipNotifier extends AsyncNotifier<FriendshipStatus> {
  RelationshipNotifier(this.userId);
  final String userId;

  @override
  FutureOr<FriendshipStatus> build() async {

    /// Need user's ID
    final matrix = await ref.watch(matrixServiceProvider.future);
    final room = await _findRelationshipRoom();

    if (room == null) {
      return FriendshipStatus.noRelationship;
    };

    /// Get the membership status in this room
    /// used to track the data about rels
    ref.watch(matrixSyncProvider);
    final members = room.getParticipants();
    
    final userMembership = 
      members.firstWhere((m) => m.id == matrix.client.userID).membership;

    final otherMembership = 
      members.firstWhere((m) => m.id != matrix.client.userID).membership;

    if (userMembership == Membership.invite) {
      return FriendshipStatus.recievedRequestCanRespond;
    }

    if (otherMembership == Membership.invite) {
      return FriendshipStatus.sentRequestAwaitingResponse;
    }

    if (
      userMembership == Membership.join &&
      otherMembership == Membership.join
    ) {
      return FriendshipStatus.friends;
    }

    return FriendshipStatus.noRelationship;
    
  }

  /// Send out a friendship request
  Future<void> sendRequest() async {

    final relationship = state.value;

    if (relationship != FriendshipStatus.noRelationship) {
      throw StateError('This user should have no relationship with $userId');
    }

    ref.read(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final roomId = await matrix.client.createRoom(
      creationContent: {
        "type": "coop.murmr.relationship"
      },
      invite: [userId],
      isDirect: true
    );

    /// (hopefully?) Update local cache
    ref.watch(matrixSyncProvider);
    
    final room = matrix.client.getRoomById(roomId);
    print("New room id is $roomId");

    if (room == null) {
      throw StateError('Room $roomId not found, need custom state event');
    }

    print("People in this room are ${room.getParticipants()}");
    
    /// Logged in user
    room.setState(
      StrippedStateEvent(
        type: "coop.murmr.relationship", 
        stateKey: matrix.client.userID!,
        content: {
          "relationship": "sentRequestAwaitingResponse"
        }, 
        senderId: matrix.client.userID!
      )
    );
    

    /// Other user
    room.setState(
      StrippedStateEvent(
        type: "coop.murmr.relationship", 
        stateKey: userId,
        content: {
          "relationship": "recievedRequestCanRespond"
        }, 
        senderId: matrix.client.userID!
      )
    );
    
    final rooomStateCheck = room.getState(
      "coop.murmr.relationship", userId
    );
    print("Room state is ${rooomStateCheck!.content["relationship"]}");

    /// User should be invited before?
    //await room.invite(userId);

    //final invitees = await room.requestParticipants();

    //print("People in this room are $invitees");

    ref.invalidateSelf();
    //ref.read(matrixSyncProvider);

  }

  /// Accept a request from a user
  Future<void> acceptRequest() async {

    final relationship = state.value;

    if (relationship != FriendshipStatus.recievedRequestCanRespond) {
      throw StateError(
        'The relationship with $userId is $relationship while trying to accept a request'
      );
    }

    final room = await _findRelationshipRoom();

    if (room == null) {
      throw StateError('Room with $userId cannot be found');
    }

    room.join();

    ref.invalidateSelf();
  }

  /// Cancel a request from a user
  /// 
  /// THINK: could be many cases, might need careful handling
  /// (a) unsending an request
  /// (b) rejecting a request
  /// (c) unfriending someone :(
  Future<void> cancelUserRequest() async {

    final matrix = await ref.watch(matrixServiceProvider.future);
    final room = await _findRelationshipRoom();

    if (room == null) {
      throw StateError('Trying to cancel request but no room found');
    }

    final relationship = state.value;

    if (relationship == null) {
      throw StateError('Trying to cancel request but no relationship found');
    }

    /// You've sent this request to the user or you recieved and want to reject
    if (
      relationship == FriendshipStatus.sentRequestAwaitingResponse ||
      relationship == FriendshipStatus.recievedRequestCanRespond
    ) {

      /// Update room state events
      room.setState(
        /// Overwrite so you never knew them
        StrippedStateEvent(
          type: "coop.murmr.relationship",
          stateKey: userId,
          content: {
            "relationship": "noRelationship"
          }, 
          /// NOTE: this could be risky? 
          /// Assuming client logged in.
          senderId: matrix.client.userID!
        )
      );

      room.setState(
        /// Overwrite so they don't see req
        StrippedStateEvent(
          type: "coop.murmr.relationship",
          stateKey: matrix.client.userID!,
          content: {
            "relationship": "noRelationship"
          }, 
          /// NOTE: this could be risky? 
          /// Assuming client logged in.
          senderId: matrix.client.userID!
        )
      );

      /// Can leave the room? Doesn't really matter
      await room.leave();
      await room.forget();

      ref.invalidateSelf();
    }
  }
 
  // Future<Room?> _getRoom(String userId) async {

  //   ref.watch(matrixSyncProvider);
  //   final matrix = await ref.watch(matrixServiceProvider.future);
  //   final rooms = matrix.client.rooms;

  //   print("FOR USER ${matrix.client.userID!} there are ${rooms.length} rooms visible");

  //   for (final room in rooms) {

  //     final members = room.getParticipants();
      
  //     if (members.length != 2) continue;

  //     if (members.any((m) => m.id == userId)) {
  //       return room;
  //     }
  //   }

  //   return null;
  // } 

  Future<Room?> _findRelationshipRoom() async {

    ref.read(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    for (final room in rooms) {

      final create = room.getState("m.room.create");

      final type = create?.content["type"];

      print("Room ${room.id} has type: $type");

      if (type != "coop.murmr.relationship") {
        continue;
      }

      final members = room.getParticipants();

      if (members.length != 2) continue;

      if (members.any((m) => m.id == userId)) {
        return room;
      }
    }

    return null;
  }
}