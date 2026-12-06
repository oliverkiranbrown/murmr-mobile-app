part of 'murmr_event.dart';

// Who put the event on: resolving the organiser Matrix IDs stored on a
// [MurmrEvent] into the display names and profiles the UI needs.

extension MurmrEventOrganisers on MurmrEvent {
  /// Display names for all organisers.
  ///
  /// Searches [acceptedUsers], [invitedUsers], and [declinedUsers] for a
  /// [MurmrProfile] matching the organiser's Matrix user ID. Falls back to
  /// extracting the localpart from the Matrix ID (e.g. `@alice:murmr.coop`
  /// → `alice`) when no matching profile is found.
  ///
  /// Returns a [List<String>] with one entry per organiser.
  List<String> get organiserNames {
    final allProfiles = [...acceptedUsers, ...invitedUsers, ...declinedUsers];
    return organisers.map((id) {
      try {
        return allProfiles.firstWhere((p) => p.matrixUserId == id).displayName;
      } catch (_) {
        // Extract localpart: @alice:murmr.coop → alice.
        return id.startsWith('@') ? id.substring(1).split(':').first : id;
      }
    }).toList();
  }

  /// [MurmrProfile] objects for all organisers.
  ///
  /// Searches [acceptedUsers], [invitedUsers], and [declinedUsers] for a real
  /// [MurmrProfile] matching each organiser's Matrix user ID. Falls back to a
  /// minimal synthetic profile (localpart as display name) when none is found —
  /// e.g. for rooms fetched before the organiser's membership synced locally.
  ///
  /// Returns a [List<MurmrProfile>] with one entry per organiser.
  List<MurmrProfile> get organiserProfiles {
    final allProfiles = [...acceptedUsers, ...invitedUsers, ...declinedUsers];
    return organisers.map((id) {
      try {
        return allProfiles.firstWhere((p) => p.matrixUserId == id);
      } catch (_) {
        final displayName = id.startsWith('@')
            ? id.substring(1).split(':').first
            : id;
        return MurmrProfile(
          identities: [
            MurmrIdentity(
              source: MurmrIdentitySource.matrix,
              matrixUserId: id,
              displayName: displayName,
              rsvpStatus: RsvpStatus.accepted,
            ),
          ],
        );
      }
    }).toList();
  }
}
