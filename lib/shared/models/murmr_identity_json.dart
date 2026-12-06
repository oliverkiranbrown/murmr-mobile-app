part of 'murmr_identity.dart';

// Reading and writing the identity payload that travels inside the
// participant lists of the `coop.murmr.event` state event.
//
// The writing side is an extension so the model file keeps only the shape of
// an identity; [_identityFromJson] backs [MurmrIdentity.fromJson].

extension MurmrIdentitySerialisation on MurmrIdentity {
  /// Serialises this identity to a JSON-compatible map.
  ///
  /// The map includes all fields so that external readers (e.g. the Next.js
  /// website) can display participant info and source without additional API
  /// calls.
  Map<String, Object?> toJson() {
    return {
      'source': source.name,
      'matrixUserId': matrixUserId,
      'phoneNumber': phoneNumber,
      'email': email,
      'displayName': displayName,
      'avatarUrl': avatarUrl?.toString(),
      'rsvpStatus': rsvpStatus.name,
      'rsvpAt': rsvpAt?.millisecondsSinceEpoch,
    };
  }
}

/// Deserialises a [MurmrIdentity] from a JSON map produced by [toJson].
///
/// [json] — the map to read from.
///
/// Unknown [source] strings default to [MurmrIdentitySource.matrix] for
/// backward compatibility with old state events that predate this field.
MurmrIdentity _identityFromJson(Map<String, Object?> json) {
  final sourceName = json['source'] as String?;
  final source = sourceName != null
      ? MurmrIdentitySource.values.byName(sourceName)
      : MurmrIdentitySource.matrix;

  final statusName = json['rsvpStatus'] as String?;
  final status = statusName != null
      ? RsvpStatus.values.byName(statusName)
      : RsvpStatus.pending;

  final rsvpAtMs = json['rsvpAt'];
  final avatarRaw = json['avatarUrl'] as String?;

  return MurmrIdentity(
    source: source,
    matrixUserId: json['matrixUserId'] as String?,
    phoneNumber: json['phoneNumber'] as String?,
    email: json['email'] as String?,
    displayName: json['displayName'] as String? ?? '',
    avatarUrl: avatarRaw != null ? Uri.tryParse(avatarRaw) : null,
    rsvpStatus: status,
    rsvpAt: rsvpAtMs is int
        ? DateTime.fromMillisecondsSinceEpoch(rsvpAtMs)
        : null,
  );
}
