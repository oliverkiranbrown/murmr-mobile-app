// One participant, on one platform, plus the enums describing where the
// identity came from and how it responded.
//
// The enums live in murmr_identity_source.dart and are re-exported below, so
// importing this file alone stays sufficient. Building an identity from a
// Matrix member, a device contact or a web RSVP lives in
// murmr_identity_factories.dart; the JSON payload lives in
// murmr_identity_json.dart. This file is the shape, and the entry points.
import 'package:flutter_contacts/flutter_contacts.dart' as phone_contacts;
import 'package:matrix/matrix.dart';

import 'murmr_identity_source.dart';

export 'murmr_identity_source.dart';

part 'murmr_identity_factories.dart';
part 'murmr_identity_json.dart';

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
  static MurmrIdentitySource sourceFromMatrixId(String matrixId) =>
      _sourceFromMatrixId(matrixId);

  /// Extracts the E.164 phone number encoded in a mautrix-whatsapp ghost ID.
  ///
  /// [matrixId] — a Matrix user ID of the form
  /// `@whatsapp_447123456789:server`.
  ///
  /// Returns the E.164 phone string (e.g. `+447123456789`), or null if
  /// [matrixId] is not a WhatsApp bridge ghost.
  static String? phoneFromWhatsAppMatrixId(String matrixId) =>
      _phoneFromWhatsAppMatrixId(matrixId);

  // ---------------------------------------------------------------------------
  // Construction
  // ---------------------------------------------------------------------------

  /// Creates a [MurmrIdentity] from a Matrix room [member].
  ///
  /// [member] — a [User] obtained from [Room.getParticipants].
  /// [rsvpAt] — optional timestamp of the membership state event.
  ///
  /// Returns null if the membership is not one of invite / join / leave (e.g.
  /// ban, knock) — such members should be excluded from participant lists.
  static MurmrIdentity? fromRoomMember(User member, {DateTime? rsvpAt}) =>
      _identityFromRoomMember(member, rsvpAt: rsvpAt);

  /// Creates a [MurmrIdentity] from a device phone contact.
  ///
  /// [contact] — a device contact fetched with `withProperties: true` so that
  /// phone numbers and the display name are fully populated.
  ///
  /// Returns a [MurmrIdentity] with [MurmrIdentitySource.phone] and
  /// [RsvpStatus.pending].
  static MurmrIdentity fromPhoneContact(phone_contacts.Contact contact) =>
      _identityFromPhoneContact(contact);

  /// Creates a [MurmrIdentity] from a `coop.murmr.external_rsvp` state event
  /// written by the invite bot.
  ///
  /// [content] — the decoded state event content map.
  ///
  /// Returns a [MurmrIdentity] with [MurmrIdentitySource.webRsvp].
  static MurmrIdentity fromExternalRsvpContent(Map<String, Object?> content) =>
      _identityFromExternalRsvpContent(content);

  /// Creates a [MurmrIdentity] from a native Matrix [Profile].
  ///
  /// [profile] — a [Profile] obtained from the Matrix Dart SDK (e.g. contact
  /// picker result).
  ///
  /// Returns a [MurmrIdentity] with [MurmrIdentitySource.matrix].
  static MurmrIdentity fromMatrixProfile(Profile profile) =>
      _identityFromMatrixProfile(profile);

  // ---------------------------------------------------------------------------
  // Serialisation
  // ---------------------------------------------------------------------------

  /// Deserialises a [MurmrIdentity] from a JSON map produced by [toJson].
  ///
  /// [json] — the map to read from.
  ///
  /// Unknown `source` strings default to [MurmrIdentitySource.matrix] for
  /// backward compatibility with old state events that predate the field.
  factory MurmrIdentity.fromJson(Map<String, Object?> json) =>
      _identityFromJson(json);
}
