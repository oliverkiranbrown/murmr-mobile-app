// One participant, on one platform, plus the enums describing where the
// identity came from and how it responded.
//
// Grouping identities into a person happens in murmr_profile.dart, which
// re-exports this file.
import 'package:flutter_contacts/flutter_contacts.dart' as phone_contacts;
import 'package:matrix/matrix.dart';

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
