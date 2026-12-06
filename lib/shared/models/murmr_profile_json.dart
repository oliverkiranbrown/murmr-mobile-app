part of 'murmr_profile.dart';

// Reading and writing a [MurmrProfile] where it travels over Matrix: inside an
// event's participant lists and inside the group-members state event.
//
// The writing side is an extension so the model file keeps only the shape of a
// profile; [_profileFromJson] backs [MurmrProfile.fromJson].

extension MurmrProfileSerialisation on MurmrProfile {
  /// Serialises this profile to a JSON-compatible map.
  ///
  /// Includes all identities so that external readers (e.g. the Next.js
  /// website) can display per-platform RSVP status.
  Map<String, Object?> toJson() {
    return {
      'identities': identities.map((i) => i.toJson()).toList(),
      // Top-level convenience fields for backward compat with Next.js readers
      // that previously read flat Profile objects.
      'userId': matrixUserId,
      'displayName': displayName,
      'avatarUrl': avatarUrl?.toString(),
      'source': primaryIdentity.source.name,
      'phoneNumber': phoneNumber,
      'rsvpStatus': rsvpStatus.name,
    };
  }

}

/// Deserialises a [MurmrProfile] from a JSON map produced by
/// [MurmrProfileSerialisation.toJson].
///
/// [json] — the map to read from.
///
/// If the map contains an `identities` list, each entry is decoded as a
/// [MurmrIdentity]. Otherwise, the map is treated as a legacy flat profile
/// (from before [MurmrProfile] existed) and wrapped in a single
/// [MurmrIdentitySource.matrix] identity for backward compatibility.
MurmrProfile _profileFromJson(Map<String, Object?> json) {
  final identitiesJson = json['identities'];
  if (identitiesJson is List && identitiesJson.isNotEmpty) {
    return MurmrProfile(
      identities: identitiesJson
          .whereType<Map>()
          .map((m) => MurmrIdentity.fromJson(Map<String, Object?>.from(m)))
          .toList(),
    );
  }

  // Legacy format: flat profile with userId / displayName / avatarUrl.
  final userId = json['userId'] as String? ?? json['matrixUserId'] as String?;
  final avatarRaw = json['avatarUrl'] as String?;
  return MurmrProfile(
    identities: [
      MurmrIdentity(
        source: MurmrIdentitySource.matrix,
        matrixUserId: userId,
        displayName: json['displayName'] as String? ?? userId ?? '',
        avatarUrl: avatarRaw != null ? Uri.tryParse(avatarRaw) : null,
        rsvpStatus: RsvpStatus.pending,
      ),
    ],
  );
}

/// Serialises a list of [MurmrProfile] objects to a JSON-compatible list of
/// maps, suitable for storing in a Matrix state event.
///
/// [profiles] — the list to serialise.
///
/// Returns a list of maps, one per profile.
List<Map<String, Object?>> murmrProfilesToJson(List<MurmrProfile> profiles) {
  return profiles.map((p) => p.toJson()).toList();
}

/// Deserialises a list of [MurmrProfile] objects from a JSON list produced by
/// [murmrProfilesToJson].
///
/// [json] — the raw JSON value from a state event map.
///
/// Unknown or malformed entries are silently skipped. Returns an empty list
/// if [json] is not a list.
List<MurmrProfile> murmrProfilesFromJson(Object? json) {
  if (json is! List) return [];
  return json
      .whereType<Map>()
      .map((m) => MurmrProfile.fromJson(Map<String, Object?>.from(m)))
      .toList();
}
