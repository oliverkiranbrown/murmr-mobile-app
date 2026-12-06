part of 'murmr_event.dart';

// Value equality for [MurmrEvent].
//
// Split out because a fifteen-field comparison plus its matching hash was the
// single largest member of the model, and says nothing about what an event
// *is*. [MurmrEvent.==] and [MurmrEvent.hashCode] stay on the class as
// one-line delegations, so the public API is unchanged.

/// Whether [a] and [other] describe the same event.
///
/// Compares every mutable field. Participant lists are compared element-wise on
/// their primary identifier (`matrixUserId`, falling back to `phoneNumber`), so
/// two events built from the same room state are equal even when the profile
/// instances themselves are different objects.
///
/// Returns false for any [Object] that is not a [MurmrEvent].
bool _eventEquals(MurmrEvent a, Object other) {
  if (identical(a, other)) return true;
  if (other is! MurmrEvent) return false;
  if (a.title != other.title) return false;
  if (a.description != other.description) return false;
  if (a.location != other.location) return false;
  if (a.startDate != other.startDate) return false;
  if (a.startTime != other.startTime) return false;
  if (a.endDate != other.endDate) return false;
  if (a.endTime != other.endTime) return false;
  if (a.hasEndTime != other.hasEndTime) return false;
  if (a.linkUrl != other.linkUrl) return false;
  if (a.linkLabel != other.linkLabel) return false;
  if (a.rsvpVisibility != other.rsvpVisibility) return false;
  if (a.invitedUsers.length != other.invitedUsers.length) return false;
  for (int i = 0; i < a.invitedUsers.length; i++) {
    if (a.invitedUsers[i] != other.invitedUsers[i]) return false;
  }
  if (a.acceptedUsers.length != other.acceptedUsers.length) return false;
  for (int i = 0; i < a.acceptedUsers.length; i++) {
    if (a.acceptedUsers[i] != other.acceptedUsers[i]) return false;
  }
  if (a.declinedUsers.length != other.declinedUsers.length) return false;
  for (int i = 0; i < a.declinedUsers.length; i++) {
    if (a.declinedUsers[i] != other.declinedUsers[i]) return false;
  }
  if (a.organisers.length != other.organisers.length) return false;
  for (int i = 0; i < a.organisers.length; i++) {
    if (a.organisers[i] != other.organisers[i]) return false;
  }
  return true;
}

/// Hash code for [event], consistent with [_eventEquals].
///
/// Participant lists hash on their primary identifiers rather than on the
/// profile objects, which is how [_eventEquals] compares them.
int _eventHashCode(MurmrEvent event) => Object.hash(
  event.title,
  event.description,
  event.location,
  event.startDate,
  event.startTime,
  event.endDate,
  event.endTime,
  event.hasEndTime,
  event.linkUrl,
  event.linkLabel,
  event.rsvpVisibility,
  Object.hashAll(
    event.invitedUsers.map((p) => p.matrixUserId ?? p.phoneNumber),
  ),
  Object.hashAll(
    event.acceptedUsers.map((p) => p.matrixUserId ?? p.phoneNumber),
  ),
  Object.hashAll(
    event.declinedUsers.map((p) => p.matrixUserId ?? p.phoneNumber),
  ),
  Object.hashAll(event.organisers),
);
