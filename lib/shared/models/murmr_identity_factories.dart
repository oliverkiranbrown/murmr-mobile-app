part of 'murmr_identity.dart';

// Turning the outside world into a [MurmrIdentity]: Matrix room members,
// device phone contacts, web-RSVP state events and Matrix SDK profiles.
//
// These are the implementations behind the static entry points on
// [MurmrIdentity]. They live here so the model file stays the *shape* of an
// identity rather than the many ways one can be built.

/// Infers the [MurmrIdentitySource] for [matrixId] by inspecting its
/// localpart prefix.
///
/// [matrixId] — a fully-qualified Matrix user ID, e.g.
/// `@whatsapp_447123456789:murmr.localhost`.
///
/// Returns [MurmrIdentitySource.whatsapp] or [MurmrIdentitySource.instagram]
/// for known bridge prefixes; otherwise [MurmrIdentitySource.matrix].
MurmrIdentitySource _sourceFromMatrixId(String matrixId) {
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
String? _phoneFromWhatsAppMatrixId(String matrixId) {
  final localpart = matrixId.split(':').first.substring(1);
  if (!localpart.startsWith('whatsapp_')) return null;
  final digits = localpart.substring('whatsapp_'.length);
  return '+$digits';
}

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
MurmrIdentity? _identityFromRoomMember(User member, {DateTime? rsvpAt}) {
  final source = _sourceFromMatrixId(member.id);
  final phone = source == MurmrIdentitySource.whatsapp
      ? _phoneFromWhatsAppMatrixId(member.id)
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
MurmrIdentity _identityFromPhoneContact(phone_contacts.Contact contact) {
  final phone = contact.phones.firstOrNull?.normalizedNumber?.isNotEmpty == true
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
MurmrIdentity _identityFromExternalRsvpContent(Map<String, Object?> content) {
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
MurmrIdentity _identityFromMatrixProfile(Profile profile) {
  return MurmrIdentity(
    source: MurmrIdentitySource.matrix,
    matrixUserId: profile.userId,
    displayName: profile.displayName ?? profile.userId,
    avatarUrl: profile.avatarUrl,
    rsvpStatus: RsvpStatus.pending,
  );
}
