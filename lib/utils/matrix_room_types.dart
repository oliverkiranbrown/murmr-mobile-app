//// Defines custom Matrix room types and subtypes used in murmr.
///
/// Two broad custom room types are currently used in murmr
/// `coop.murmr.relationship` for mates + groups and
/// 'coop.murmr.event' for actual events. These must be
/// defined in the homeserver config under `additional_event_types`
/// in order for any custom state events murmr uses to be rendered and persisted correctly.
///
/// These are used when creating rooms in the 'creationContent' field.
const relationshipRoomType = 'coop.murmr.relationship';
const eventRoomType = 'coop.murmr.event';

/// --- Custom Relationship Room State Events ---
/// The Matrix room type used to identify friend group rooms.
const groupStateEventType = 'coop.murmr.relationship.group';

/// One-on-one relationship rooms don't need an additional state event
const friendStateEventType = 'coop.murmr.relationship.friend';

/// --- Event room subtypes ---
const rsvpStateEventType = 'coop.murmr.event.external_rsvp';

/// Placeholder before defining more fine-grained event subtypes
const eventDetailsStateEventType = 'coop.murmr.event.type';

/// Minimal, intentionally-public subset of event data: title, schedule,
/// location, and aggregate RSVP count — never the invitee/attendee list.
///
/// This is the only event state the hookshot bot and the Next.js public-link
/// page are meant to read. It does NOT, by itself, stop the hookshot bot from
/// reading [eventDetailsStateEventType] too: any joined room member has full
/// read access to all room state regardless of event type, so this is a data
/// minimisation measure, not an access-control boundary. A hard boundary
/// requires encrypting [eventDetailsStateEventType] (see issue #49) so
/// hookshot lacks the key to decrypt it.
const eventExternalSummaryStateEventType = 'coop.murmr.event.external_summary';
