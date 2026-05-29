import 'package:matrix/matrix.dart';
import 'package:flutter_contacts/flutter_contacts.dart' as phone_contacts;

/// The platform / channel through which a participant was invited to or
/// discovered a murmr event.
enum MurmrIdentitySource {
  /// A native Matrix account on any homeserver.
  matrix,

  /// A standard phone number contact from user's device
  /// (not discovered via Matrix, but linked via phone number).
  phone,

  /// A mautrix-whatsapp bridge ghost account.
  ///
  /// Matrix user IDs follow the pattern `@whatsapp_<E164digits>:<server>`,
  /// where `<E164digits>` is the phone number without the leading `+`.
  whatsapp,

  /// A mautrix-instagram bridge ghost account.
  ///
  /// Matrix user IDs follow the pattern `@instagram_<username>:<server>`.
  instagram,

  /// A participant who RSVPd via the public event link on the Next.js website
  /// without yet having a Matrix account.
  ///
  /// Their data arrives as a `coop.murmr.external_rsvp` state event written
  /// by the invite bot.
  webRsvp,
}

/// The RSVP status of a participant for a murmr event.
enum RsvpStatus {
  /// Invited but has not yet responded (`Membership.invite` in Matrix).
  pending,

  /// Accepted the invite (`Membership.join` in Matrix, or `status: accepted`
  /// in a web-RSVP state event).
  accepted,

  /// Declined the invite (`Membership.leave` in Matrix, or `status: declined`
  /// in a web-RSVP state event).
  declined,
}

/// A single platform-specific identity belonging to one real person.
///
/// A person may have multiple [MurmrIdentity] objects (one per platform) which
/// are grouped into a [MurmrProfile] via phone-number-based merging.
class MurmrIdentity {
  /// Which platform this identity belongs to.
  final MurmrIdentitySource source;

  /// The Matrix user ID for this identity.
  ///
  /// Null only for [MurmrIdentitySource.webRsvp, MurmrIdentitySource.phone]
  /// participants who have not yet created a Matrix account.
  final String? matrixUserId;

  /// The participant's phone number in E.164 format (e.g. `+447123456789`).
  ///
  /// This is the **merge key** used by [MurmrProfile.mergeIdentities] to group
  /// identities belonging to the same real person.
  ///
  /// For [MurmrIdentitySource.whatsapp] identities this is extracted from the
  /// Matrix user ID via [phoneFromWhatsAppMatrixId]. For web RSVPs it is read
  /// from the `coop.murmr.external_rsvp` state event content. Null if
  /// unavailable (e.g. Instagram, native Matrix without 3PID registered).
  final String? phoneNumber;

  /// Email address, populated only for [MurmrIdentitySource.webRsvp] entries.
  final String? email;

  /// Display name shown in the UI for this identity.
  final String displayName;

  /// Optional avatar URL for this identity.
  final Uri? avatarUrl;

  /// This identity's RSVP status for the event.
  final RsvpStatus rsvpStatus;

  /// When this identity last responded.
  ///
  /// Used by [MurmrProfile.rsvpStatus] to implement "latest response wins"
  /// when a merged profile has identities from multiple platforms.
  final DateTime? rsvpAt;

  /// Creates an immutable [MurmrIdentity].
  const MurmrIdentity({
    required this.source,
    required this.displayName,
    required this.rsvpStatus,
    this.matrixUserId,
    this.phoneNumber,
    this.email,
    this.avatarUrl,
    this.rsvpAt,
  });

  // ---------------------------------------------------------------------------
  // Source detection
  // ---------------------------------------------------------------------------

  /// Infers the [MurmrIdentitySource] for [matrixId] by inspecting its
  /// localpart prefix.
  ///
  /// [matrixId] — a fully-qualified Matrix user ID, e.g.
  /// `@whatsapp_447123456789:murmr.localhost`.
  ///
  /// Returns [MurmrIdentitySource.whatsapp] or [MurmrIdentitySource.instagram]
  /// for known bridge prefixes; otherwise [MurmrIdentitySource.matrix].
  static MurmrIdentitySource sourceFromMatrixId(String matrixId) {
    final localpart = matrixId.split(':').first.substring(1); // strip @
    if (localpart.startsWith('whatsapp_')) return MurmrIdentitySource.whatsapp;
    if (localpart.startsWith('instagram_')) {
      return MurmrIdentitySource.instagram;
    }
    return MurmrIdentitySource.matrix;
  }

  /// Extracts the E.164 phone number encoded in a mautrix-whatsapp ghost ID.
  ///
  /// mautrix-whatsapp encodes phone numbers as the localpart suffix after
  /// `whatsapp_`, without the leading `+`.  This method re-adds it.
  ///
  /// [matrixId] — a Matrix user ID of the form
  /// `@whatsapp_447123456789:server`.
  ///
  /// Returns the E.164 phone string (e.g. `+447123456789`), or null if
  /// [matrixId] is not a whatsapp bridge ghost.
  static String? phoneFromWhatsAppMatrixId(String matrixId) {
    final localpart = matrixId.split(':').first.substring(1);
    if (!localpart.startsWith('whatsapp_')) return null;
    final digits = localpart.substring('whatsapp_'.length);
    return '+$digits';
  }

  // ---------------------------------------------------------------------------
  // Construction helpers
  // ---------------------------------------------------------------------------

  /// Creates a [MurmrIdentity] from a Matrix room [member].
  ///
  /// Infers [source] from the member's Matrix user ID prefix. For WhatsApp
  /// ghosts, extracts [phoneNumber] from the ID. Maps [Membership] to
  /// [RsvpStatus].
  ///
  /// [member] — a [User] obtained from [Room.getParticipants].
  /// [rsvpAt] — optional timestamp of the membership state event.
  ///
  /// Returns null if the membership is not one of invite / join / leave (e.g.
  /// ban, knock) — such members should be excluded from participant lists.
  static MurmrIdentity? fromRoomMember(User member, {DateTime? rsvpAt}) {
    final source = sourceFromMatrixId(member.id);
    final phone = source == MurmrIdentitySource.whatsapp
        ? phoneFromWhatsAppMatrixId(member.id)
        : null;

    final status = switch (member.membership) {
      Membership.invite => RsvpStatus.pending,
      Membership.join => RsvpStatus.accepted,
      Membership.leave => RsvpStatus.declined,
      _ => null,
    };
    if (status == null) return null;

    return MurmrIdentity(
      source: source,
      matrixUserId: member.id,
      phoneNumber: phone,
      displayName: member.displayName ?? member.id,
      avatarUrl: member.avatarUrl,
      rsvpStatus: status,
      rsvpAt: rsvpAt,
    );
  }

  /// Creates a [MurmrIdentity] from a device phone contact.
  ///
  /// [contact] must be fetched with [withProperties: true] so that phone
  /// numbers and [phone_contacts.Contact.displayName] are fully populated.
  ///
  /// Prefers [phone_contacts.Phone.normalizedNumber] (E.164 format) over the
  /// raw number so it can be matched against WhatsApp bridge ghost IDs.
  ///
  /// Returns a [MurmrIdentity] with [MurmrIdentitySource.phone] and
  /// [RsvpStatus.pending].
  static MurmrIdentity fromPhoneContact(phone_contacts.Contact contact) {
    final phone =
        contact.phones.firstOrNull?.normalizedNumber?.isNotEmpty == true
        ? contact.phones.firstOrNull?.normalizedNumber
        : contact.phones.firstOrNull?.number;
    final name = contact.displayName?.isNotEmpty == true
        ? contact.displayName!
        : (phone ?? 'Unknown Contact');
    return MurmrIdentity(
      source: MurmrIdentitySource.phone,
      matrixUserId: null,
      phoneNumber: phone,
      displayName: name,
      avatarUrl: null,
      rsvpStatus: RsvpStatus.pending,
    );
  }

  /// Creates a [MurmrIdentity] from a `coop.murmr.external_rsvp` state event
  /// [content] written by the invite bot.
  ///
  /// [content] — the decoded state event content map.
  ///
  /// Returns a [MurmrIdentity] with [source] set to
  /// [MurmrIdentitySource.webRsvp] and [matrixUserId] null.
  static MurmrIdentity fromExternalRsvpContent(Map<String, Object?> content) {
    final rsvpAtMs = content['rsvpAt'];
    return MurmrIdentity(
      source: MurmrIdentitySource.webRsvp,
      matrixUserId: null,
      phoneNumber: content['phoneNumber'] as String?,
      displayName: content['displayName'] as String? ?? 'Guest',
      avatarUrl: null,
      rsvpStatus:
          RsvpStatus.values.asNameMap()[content['status'] as String? ?? ''] ??
          RsvpStatus.pending,
      rsvpAt: rsvpAtMs is int
          ? DateTime.fromMillisecondsSinceEpoch(rsvpAtMs)
          : null,
    );
  }

  /// Creates a [MurmrIdentity] from a native Matrix [Profile].
  ///
  /// [profile] — a [Profile] obtained from the Matrix Dart SDK (e.g. contact
  /// picker result).
  ///
  /// Returns a [MurmrIdentity] with [source] set to
  /// [MurmrIdentitySource.matrix].
  static MurmrIdentity fromMatrixProfile(Profile profile) {
    return MurmrIdentity(
      source: MurmrIdentitySource.matrix,
      matrixUserId: profile.userId,
      displayName: profile.displayName ?? profile.userId,
      avatarUrl: profile.avatarUrl,
      rsvpStatus: RsvpStatus.pending,
    );
  }

  // ---------------------------------------------------------------------------
  // Serialisation
  // ---------------------------------------------------------------------------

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

  /// Deserialises a [MurmrIdentity] from a JSON map produced by [toJson].
  ///
  /// [json] — the map to read from.
  ///
  /// Unknown [source] strings default to [MurmrIdentitySource.matrix] for
  /// backward compatibility with old state events that predate this field.
  factory MurmrIdentity.fromJson(Map<String, Object?> json) {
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
}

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
