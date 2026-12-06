// One real person, across every platform they appear on.
//
// The per-platform identities and their enums live in murmr_identity.dart and
// are re-exported below, so importing this file alone is still sufficient.
import 'package:matrix/matrix.dart';

import 'murmr_identity.dart';

export 'murmr_identity.dart';

/// A unified representation of one real person across all platforms.
///
/// A [MurmrProfile] holds one or more [MurmrIdentity] objects — one per
/// platform account belonging to the same person. Identities are grouped by
/// shared phone number via [MurmrProfile.mergeIdentities].
///
/// For RSVP resolution, the identity with the most recent [MurmrIdentity.rsvpAt]
/// wins ("latest response wins").
///
/// The class exposes [userId], [displayName], and [avatarUrl] getters that
/// mirror the Matrix SDK's [Profile] interface, allowing most callsites to use
/// [MurmrProfile] in place of [Profile] with minimal changes.
class MurmrProfile {
  /// All platform identities belonging to this person.
  ///
  /// Never empty — a [MurmrProfile] always has at least one identity.
  final List<MurmrIdentity> identities;

  /// Creates an immutable [MurmrProfile].
  ///
  /// [identities] must not be empty.
  const MurmrProfile({required this.identities})
    : assert(
        identities.length > 0,
        'MurmrProfile must have at least one identity',
      );

  // ---------------------------------------------------------------------------
  // Derived getters
  // ---------------------------------------------------------------------------

  /// The primary identity used for display and Matrix SDK operations.
  ///
  /// Preference order: matrix > whatsapp > instagram > webRsvp.
  MurmrIdentity get primaryIdentity {
    const order = [
      MurmrIdentitySource.matrix,
      MurmrIdentitySource.whatsapp,
      MurmrIdentitySource.instagram,
      MurmrIdentitySource.phone,
      MurmrIdentitySource.webRsvp,
    ];
    for (final src in order) {
      final match = identities.where((i) => i.source == src).firstOrNull;
      if (match != null) return match;
    }
    return identities.first;
  }

  /// Resolved RSVP status across all identities.
  ///
  /// Matrix room membership (including bridge ghost accounts) is authoritative
  /// and always takes precedence over [MurmrIdentitySource.webRsvp] state
  /// events, which represent invite *requests* rather than confirmed responses.
  /// This prevents a stale `pending` webRsvp entry from overriding a
  /// subsequent Matrix join.
  ///
  /// When no Matrix/bridge identity is present, the webRsvp identity with the
  /// most recent [MurmrIdentity.rsvpAt] timestamp wins.
  RsvpStatus get rsvpStatus {
    // Prefer any Matrix/bridge identity — their membership IS the RSVP answer.
    final matrixLike = identities
        .where(
          (i) =>
              i.source == MurmrIdentitySource.matrix ||
              i.source == MurmrIdentitySource.whatsapp ||
              i.source == MurmrIdentitySource.instagram,
        )
        .firstOrNull;
    if (matrixLike != null) return matrixLike.rsvpStatus;

    // No Matrix membership — resolve by latest timestamp across webRsvp entries.
    final withTimestamp = identities.where((i) => i.rsvpAt != null).toList();
    if (withTimestamp.isEmpty) return primaryIdentity.rsvpStatus;
    return withTimestamp
        .reduce((a, b) => a.rsvpAt!.isAfter(b.rsvpAt!) ? a : b)
        .rsvpStatus;
  }

  /// The primary Matrix user ID for this person.
  ///
  /// Used for Matrix SDK operations (inviting, membership checks).
  /// Null only for pure web RSVP participants who have not yet created a
  /// Matrix account.
  String? get matrixUserId => primaryIdentity.matrixUserId;

  /// Backward-compat alias for [matrixUserId], matching the [Profile] interface.
  String? get userId => matrixUserId;

  /// Display name derived from the primary identity.
  String get displayName => primaryIdentity.displayName;

  /// Get just the first name of the user
  String get firstName => displayName.split(' ').first;

  /// Avatar URL derived from the primary identity.
  Uri? get avatarUrl => primaryIdentity.avatarUrl;

  /// The shared phone number across all identities, if known.
  ///
  /// This is the merge key — identities with matching phone numbers are
  /// grouped into the same [MurmrProfile] by [mergeIdentities].
  String? get phoneNumber =>
      identities.where((i) => i.phoneNumber != null).firstOrNull?.phoneNumber;

  /// A stable, non-null key for tracking this profile in selection sets.
  ///
  /// Prefers [matrixUserId], then [phoneNumber], then [displayName] as a
  /// last resort. Allows pickers to manage selection state uniformly across
  /// Matrix contacts and phone-only contacts with a single [Set<String>].
  String get selectionKey => matrixUserId ?? phoneNumber ?? displayName;

  // ---------------------------------------------------------------------------
  // Merging
  // ---------------------------------------------------------------------------

  /// Merges a flat list of [MurmrIdentity] objects into [MurmrProfile] objects.
  ///
  /// Identities sharing the same [MurmrIdentity.phoneNumber] are grouped into
  /// one profile. Identities with no phone number each become their own
  /// profile, since there is no signal to link them.
  ///
  /// [identities] — all identities collected from Matrix membership and
  /// external RSVP state events for an event room.
  ///
  /// Returns a list of merged [MurmrProfile] objects.
  static List<MurmrProfile> mergeIdentities(List<MurmrIdentity> identities) {
    final byPhone = <String, List<MurmrIdentity>>{};
    final noPhone = <MurmrIdentity>[];

    for (final identity in identities) {
      final phone = identity.phoneNumber;
      if (phone != null) {
        byPhone.putIfAbsent(phone, () => []).add(identity);
      } else {
        noPhone.add(identity);
      }
    }

    return [
      ...byPhone.values.map((group) => MurmrProfile(identities: group)),
      ...noPhone.map((i) => MurmrProfile(identities: [i])),
    ];
  }

  // ---------------------------------------------------------------------------
  // Construction helpers
  // ---------------------------------------------------------------------------

  /// Creates a [MurmrProfile] wrapping a single native Matrix [Profile].
  ///
  /// [profile] — a [Profile] obtained from the Matrix Dart SDK.
  ///
  /// Returns a [MurmrProfile] with a single [MurmrIdentitySource.matrix]
  /// identity and [RsvpStatus.pending].
  factory MurmrProfile.fromMatrixProfile(Profile profile) {
    return MurmrProfile(identities: [MurmrIdentity.fromMatrixProfile(profile)]);
  }

  // ---------------------------------------------------------------------------
  // Serialisation
  // ---------------------------------------------------------------------------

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

  /// Deserialises a [MurmrProfile] from a JSON map produced by [toJson].
  ///
  /// [json] — the map to read from.
  ///
  /// If the map contains an `identities` list, each entry is decoded as a
  /// [MurmrIdentity]. Otherwise, the map is treated as a legacy flat profile
  /// (from before [MurmrProfile] existed) and wrapped in a single
  /// [MurmrIdentitySource.matrix] identity for backward compatibility.
  factory MurmrProfile.fromJson(Map<String, Object?> json) {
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

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MurmrProfile) return false;
    // Two profiles are equal if they share the same primary identifier.
    final thisKey = matrixUserId ?? phoneNumber;
    final otherKey = other.matrixUserId ?? other.phoneNumber;
    return thisKey != null && thisKey == otherKey;
  }

  @override
  int get hashCode =>
      (matrixUserId ?? phoneNumber ?? identities.first.displayName).hashCode;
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
