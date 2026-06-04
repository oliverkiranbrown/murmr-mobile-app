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