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
