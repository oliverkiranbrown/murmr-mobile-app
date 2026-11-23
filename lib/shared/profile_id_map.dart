import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';

/// Extracts Matrix user IDs from a list of [MurmrProfile] objects.
///
/// Only profiles that have a Matrix account ([MurmrProfile.matrixUserId] 
/// is non-null) are included. Web-RSVP-only profiles without a Matrix account are
/// silently skipped, since they cannot be invited via the Matrix room invite API.
///
/// [profiles] — the list of profiles to extract IDs from.
///
/// Returns a mutable list of Matrix user ID strings.
List<String> profileToMatrixIds(List<MurmrProfile> profiles) {
  return profiles.map((p) => p.matrixUserId).whereType<String>().toList();
}
