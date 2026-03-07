

import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/user_status.dart';
import 'package:matrix/matrix.dart';

final relationshipProvider = 
  AsyncNotifierProvider.autoDispose.family<
    RelationshipNotifier, 
    FriendshipStatus, 
    String
  >(RelationshipNotifier.new);

class RelationshipNotifier extends AsyncNotifier<FriendshipStatus> {
  RelationshipNotifier(this.userId);
  final String userId;

  @override
  FutureOr<FriendshipStatus> build() async {

    ref.read(matrixSyncProvider); 

    /// Need user's ID
    final matrix = await ref.watch(matrixServiceProvider.future);
    
    /// Note: slight redundancy, getting state event twice
    final room = await _getRoom(userId);

    if (room == null) {
      print('No room found getting relationship for $userId');
      return FriendshipStatus.noRelationship;
    };

    print("Found room ${room.id}");

    /// Search through state events room with requested user
    /// And then extract the logged-in users relatonship
    final relationshipState = room.getState(
      "coop.murmr.relationship", matrix.client.userID!
    );

    if (relationshipState == null) {
      throw StateError('Relationship for user $userId cannot be found');
    };

    /// Check content of payload
    final relationship = relationshipState.content["relationship"] as String?;

    print("From inside provider $relationship");

    if (relationship == null) return FriendshipStatus.noRelationship;

    return FriendshipStatus.fromString(relationship);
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
      /// Update the room metadata for both users
      // initialState: [
      //   /// Logged-in user
      //   StateEvent(
      //     type: "coop.murmr.relationship",
      //     stateKey: matrix.client.userID,
      //     content: {
      //       "relationship": "sentRequestAwaitingResponse"
      //     }
      //   ),
      //   /// Other user 
      //   StateEvent(
      //     type: "coop.murmr.relationship",
      //     stateKey: userId,
      //     content: {
      //       "relationship": "recievedRequestCanRespond"
      //     }
      //   )
      // ],
      invite: [
        userId
      ],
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
    print('Set state 1');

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
    print('Set state 2');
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

    final room = await _getRoom(userId);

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

    final room = await _getRoom(userId);
    final matrix = await ref.watch(matrixServiceProvider.future);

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
 
  Future<Room?> _getRoom(String userId) async {

    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    print("FOR USER ${matrix.client.userID!} there are ${rooms.length} rooms visible");

    // Can find the rooms
    for (final room in rooms) {

      // Can't find the state for users who are invited
      // Note: state used twice so use diff variable name?
      final roomState = room.getState("coop.murmr.relationship", userId);

      // Instead of trying to access the state, we might need to just return the
      // room by searching through more simplu

      if (roomState == null) {
        print("NO STATE FOUND FOR ROOM ${room.id}");
        continue;
      };

      print("The state of this room is ${roomState.content["relationship"]}");

      return room;
    }

    print('New strat');
    /// Try a different room search strategfy
    for (final room in rooms) {

      final members = room.getParticipants();
      
      if (members.length != 2) {
        print('There are ${members.length} members in room ${room.id}');
      };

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
        return room;
      }
    }

    return null;
  } 
}