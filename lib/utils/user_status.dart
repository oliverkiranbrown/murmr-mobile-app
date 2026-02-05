/// List the possible relationships that one user can have with another
/// 
/// [uncontacted] = the users have no previous interaction
/// [requested] = one user has made a friend request to another
/// [friends] = a user made a friend request and the other accepted
/// [blocked] = a user has blocked another user
enum UserStatus {
  uncontacted,
  requested,
  friends,
  blocked
}