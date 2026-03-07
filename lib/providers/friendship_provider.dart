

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
    
    final room = await _getRoom(userId);

    if (room == null) return FriendshipStatus.noRelationship;

    /// Search through state events to find userId
    final relationshipState = room.getState(
      "coop.murmr.relationship", userId
    );

    if (relationshipState == null) {
      throw StateError('Relationship for user $userId cannot be found');
    };

    /// Check content of payload
    final relationship = relationshipState.content["relationship"] as String?;

    if (relationship == null) return FriendshipStatus.noRelationship;

    return FriendshipStatus.fromString(relationship);
  }

  /// Send out a friendship request
  Future<void> sendRequest() async {

    ref.read(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    await matrix.client.createRoom(
      creationContent: {
        "type": "coop.murmr.relationship"
      },
      /// Update the room metadata for both users
      initialState: [
        /// Logged-in user
        StateEvent(
          type: "coop.murmr.relationship",
          stateKey: matrix.client.userID,
          content: {
            "relationship": "sentRequestAwaitingResponse"
          }
        ),
        /// Other user 
        StateEvent(
          type: "coop.murmr.relationship",
          stateKey: userId,
          content: {
            "relationship": "recievedRequestCanRespond"
          }
        )
      ],
      invite: [
        userId
      ],
      isDirect: true
    );
  }

  /// Accept a request from a user
  Future<void> acceptRequest() async {

    ref.read(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    final relationship = state.value;

    if (relationship == FriendshipStatus.recievedRequestCanRespond) {

    }
  }

  Future<Room?> _getRoom(String userId) async {

    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    for (final room in rooms) {

      final state = room.getState("coop.murmr.relationship", userId);

      if (state == null) continue;

      return room;
    }

    return null;
  } 

}