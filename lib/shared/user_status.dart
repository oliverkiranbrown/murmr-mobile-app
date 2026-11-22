import 'package:matrix/matrix_api_lite/generated/model.dart';
/// List the possible relationships that one user can have with another
/// 
/// [uncontacted] = the users have no previous interaction
/// [requested] = one user has made a friend request to another
/// [friends] = a user made a friend request and the other accepted
/// [blocked] = a user has blocked another user
extension MembershipUI on Membership? {
  String get label => switch (this) {
    null => 'Add Friend',
    Membership.invite => 'Cancel request',
    Membership.join => 'Message',
    Membership.ban => 'Blocked',
    _ => 'Unsupported state'
  };

  bool get canSendRequest => this == null;
}

enum FriendshipStatus {
  noRelationship,
  sentRequestAwaitingResponse,
  recievedRequestCanRespond,
  friends,
  userIsBanned,
  hasBannedUser;

  /// Helper to convert from sring values to Enum
  static FriendshipStatus fromString(String value) {
    for (var relationship in FriendshipStatus.values) {
      if (relationship.name == value) {
        return relationship;
      }
    }
    throw ArgumentError('No relationship found for $value');
  }
}