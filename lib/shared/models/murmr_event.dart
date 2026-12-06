import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/models/murmr_location.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

part 'murmr_event_json.dart';
part 'murmr_event_room.dart';

/// Sentinel value used by [MurmrEvent.copyWith] to distinguish "keep current
/// value (even if null)" from "set to a new value".
const _sentinel = Object();

/// Matrix user ID of the hookshot bot that services external RSVP lookups.
///
/// The bot is invited to every event room at creation time and auto-joins via
/// the appservice registration. It must remain in the room to write state
/// events, but should never appear in any UI participant list.
const externalInviteBotId = '@hookshot:murmr.coop';

/// Represents a murmr event, mapping to a Matrix room of type
/// `coop.murmr.event`.
///
/// Instances are created either from user input (via [MurmrEvent.copyWith] on
/// the draft state) or by deserialising the room's custom state event via
/// [MurmrEvent.fromRoom].
///
/// All mutable fields are stored in the `coop.murmr.event` state event, not in
/// `m.room.create` (which is immutable).
///
/// [acceptedUsers], [declinedUsers] are runtime-only — populated from Matrix
/// room membership and external RSVP state events in [MurmrEvent.fromRoom] and
/// never written to the state event JSON.
class MurmrEvent {
  /// Human-readable event title, mirrored to the Matrix room name.
  final String title;

  /// Optional description for the event, mirrored to the Matrix room topic.
  final String description;

  /// Optional structured location for the event.
  ///
  /// `null` indicates no location has been set.
  final MurmrLocation? location;

  /// Optional start date (without time component).
  final DateTime? startDate;

  /// Optional start time (without date component).
  final TimeOfDay? startTime;

  /// Optional end date (without time component).
  final DateTime? endDate;

  /// Optional end time (without date component).
  final TimeOfDay? endTime;

  /// Whether an end time has been enabled for this event.
  final bool hasEndTime;

  /// Participants with a pending invite who have not yet responded.
  ///
  /// In draft mode this field holds the full selection of users to invite.
  /// After [MurmrEvent.fromRoom], it contains only participants whose resolved
  /// RSVP status is [RsvpStatus.pending].
  ///
  /// Each [MurmrProfile] may represent a person across multiple platforms
  /// (Matrix, WhatsApp bridge, web RSVP) merged by phone number.
  final List<MurmrProfile> invitedUsers;

  /// Participants who have accepted the invite.
  ///
  /// Populated by [MurmrEvent.fromRoom] from live Matrix membership and
  /// external RSVP state events. Also serialised to JSON by [toJson] so
  /// external readers (e.g. the Next.js website) can display RSVP status
  /// without separate membership lookups.
  final List<MurmrProfile> acceptedUsers;

  /// Participants who have declined the invite.
  ///
  /// Populated by [MurmrEvent.fromRoom] from live Matrix membership and
  /// external RSVP state events. Also serialised to JSON by [toJson].
  final List<MurmrProfile> declinedUsers;

  /// Optional external link URL (e.g. a ticket purchase page).
  ///
  /// Empty string indicates no link has been set.
  final String linkUrl;

  /// Optional display label for [linkUrl] (e.g. "Buy Tickets").
  ///
  /// Falls back to [linkUrl] when empty.
  final String linkLabel;

  /// Whether attendees can see the full RSVP breakdown (accepted / pending /
  /// declined).
  ///
  /// When `true` (default), all room members can see who has accepted,
  /// declined, or is still pending.  When `false`, only the organiser sees
  /// the breakdown; attendees see only a summary count.
  ///
  /// Stored in the `coop.murmr.event` state event so it survives server
  /// restarts and is visible to all joined members.
  final bool rsvpVisibility;

  /// Matrix user IDs of the event organisers.
  ///
  /// Currently always a list of exactly one ID (the room creator). Stored as
  /// raw Matrix IDs (e.g. `@alice:murmr.coop`). Kept as a list to allow
  /// co-organiser support in future without a schema change.
  ///
  /// For rooms created before this field was introduced, [MurmrEvent.fromRoom]
  /// falls back to the `creator` field from `m.room.create`.
  final List<String> organisers;

  /// Whether the organiser has opted in to a public, unauthenticated web
  /// link for this event.
  ///
  /// Runtime-only — populated from the dedicated
  /// [eventPublicLinkStateEventType] state event in [MurmrEvent.fromRoom],
  /// never written to [toJson] or [toExternalSummaryJson]. Defaults to
  /// `false`.
  ///
  /// Set in two places: at creation, via the "Create Event" draft (see
  /// [toPublicLinkJson], written into `initialState` by
  /// `MurmrEventActions.sendEvent`); after creation, via the standalone,
  /// immediate-effect `MurmrEventActions.setPublicLinkEnabled` call on the
  /// event's own screen — never through the edit-draft/"Update Event" flow,
  /// so a cancelled edit can never misrepresent whether public sharing is on.
  final bool isPubliclyShared;

  /// Creates an immutable [MurmrEvent].
  ///
  /// All fields are optional; unset fields default to empty strings, `null`,
  /// `false`, or empty lists as appropriate.
  const MurmrEvent({
    this.title = '',
    this.description = '',
    this.location,
    this.startDate,
    this.startTime,
    this.endDate,
    this.endTime,
    this.hasEndTime = false,
    this.invitedUsers = const [],
    this.acceptedUsers = const [],
    this.declinedUsers = const [],
    this.linkUrl = '',
    this.linkLabel = '',
    this.rsvpVisibility = true,
    this.organisers = const [],
    this.isPubliclyShared = false,
  });

  /// Returns a copy of this event with the specified fields replaced.
  ///
  /// Because [location] is nullable, a sentinel object is used to distinguish
  /// "caller did not pass location" (keep current value) from "caller passed
  /// `null`" (clear the location).
  ///
  /// All other fields use standard `??` coalescing.
  MurmrEvent copyWith({
    String? title,
    String? description,
    Object? location = _sentinel,
    DateTime? startDate,
    TimeOfDay? startTime,
    DateTime? endDate,
    TimeOfDay? endTime,
    bool? hasEndTime,
    List<MurmrProfile>? invitedUsers,
    List<MurmrProfile>? acceptedUsers,
    List<MurmrProfile>? declinedUsers,
    String? linkUrl,
    String? linkLabel,
    bool? rsvpVisibility,
    List<String>? organisers,
    bool? isPubliclyShared,
  }) {
    return MurmrEvent(
      title: title ?? this.title,
      description: description ?? this.description,
      // If the caller did not pass `location`, keep the current value.
      // If they explicitly passed null, clear it.
      location: location == _sentinel
          ? this.location
          : location as MurmrLocation?,
      startDate: startDate ?? this.startDate,
      startTime: startTime ?? this.startTime,
      endDate: endDate ?? this.endDate,
      endTime: endTime ?? this.endTime,
      hasEndTime: hasEndTime ?? this.hasEndTime,
      invitedUsers: invitedUsers ?? this.invitedUsers,
      acceptedUsers: acceptedUsers ?? this.acceptedUsers,
      declinedUsers: declinedUsers ?? this.declinedUsers,
      linkUrl: linkUrl ?? this.linkUrl,
      linkLabel: linkLabel ?? this.linkLabel,
      rsvpVisibility: rsvpVisibility ?? this.rsvpVisibility,
      organisers: organisers ?? this.organisers,
      isPubliclyShared: isPubliclyShared ?? this.isPubliclyShared,
    );
  }

  /// Get a set of identiy sources for this event, used to render the
  /// send UI with the correct platforms
  Set<MurmrIdentitySource> get identitySources {
    final sources = <MurmrIdentitySource>{};
    for (final profile in [
      ...invitedUsers,
      ...acceptedUsers,
      ...declinedUsers,
    ]) {
      for (final identity in profile.identities) {
        sources.add(identity.source);
      }
    }
    return sources;
  }

  /// Deserialises a [MurmrEvent] from a JSON map previously produced by
  /// [toJson].
  ///
  /// [json] — the map to read from. Missing fields default to empty strings,
  /// `null`, `false`, or empty lists as appropriate.
  ///
  /// All three participant lists are restored from the stored profile objects.
  /// Entries without a `source` field are treated as legacy native Matrix
  /// profiles for backward compatibility. When reading a live room, prefer
  /// [MurmrEvent.fromRoom] which derives membership from authoritative Matrix
  /// state.
  ///
  /// Returns a [MurmrEvent] populated from [json].
  factory MurmrEvent.fromJson(Map<String, Object?> json) =>
      _eventFromJson(json);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MurmrEvent) return false;
    if (title != other.title) return false;
    if (description != other.description) return false;
    if (location != other.location) return false;
    if (startDate != other.startDate) return false;
    if (startTime != other.startTime) return false;
    if (endDate != other.endDate) return false;
    if (endTime != other.endTime) return false;
    if (hasEndTime != other.hasEndTime) return false;
    if (linkUrl != other.linkUrl) return false;
    if (linkLabel != other.linkLabel) return false;
    if (rsvpVisibility != other.rsvpVisibility) return false;
    if (invitedUsers.length != other.invitedUsers.length) return false;
    for (int i = 0; i < invitedUsers.length; i++) {
      if (invitedUsers[i] != other.invitedUsers[i]) return false;
    }
    if (acceptedUsers.length != other.acceptedUsers.length) return false;
    for (int i = 0; i < acceptedUsers.length; i++) {
      if (acceptedUsers[i] != other.acceptedUsers[i]) return false;
    }
    if (declinedUsers.length != other.declinedUsers.length) return false;
    for (int i = 0; i < declinedUsers.length; i++) {
      if (declinedUsers[i] != other.declinedUsers[i]) return false;
    }
    if (organisers.length != other.organisers.length) return false;
    for (int i = 0; i < organisers.length; i++) {
      if (organisers[i] != other.organisers[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    title,
    description,
    location,
    startDate,
    startTime,
    endDate,
    endTime,
    hasEndTime,
    linkUrl,
    linkLabel,
    rsvpVisibility,
    Object.hashAll(invitedUsers.map((p) => p.matrixUserId ?? p.phoneNumber)),
    Object.hashAll(acceptedUsers.map((p) => p.matrixUserId ?? p.phoneNumber)),
    Object.hashAll(declinedUsers.map((p) => p.matrixUserId ?? p.phoneNumber)),
    Object.hashAll(organisers),
  );

  /// Constructs a [MurmrEvent] from the state events of a Matrix [room] of
  /// type `coop.murmr.event`.
  ///
  /// Reads the custom `coop.murmr.event` state event for structured metadata
  /// (dates, times, location, rsvpVisibility). Falls back to [Room.name] /
  /// [Room.topic] for title and description if the custom state event is absent.
  ///
  /// Participants are built from three sources and merged by phone number:
  /// 1. Matrix room membership — native Matrix users and mautrix bridge ghosts.
  ///    Source is inferred from the Matrix user ID prefix.
  /// 2. Phone invitees
  /// 2. `coop.murmr.event.external_rsvp` state events — written by the invite bot
  ///    when someone RSVPs via the public Next.js event link without a Matrix
  ///    account.
  ///
  /// Merged [MurmrProfile] objects are then split into three lists by resolved
  /// RSVP status:
  /// - [invitedUsers] — [RsvpStatus.pending]
  /// - [acceptedUsers] — [RsvpStatus.accepted]
  /// - [declinedUsers] — [RsvpStatus.declined]
  ///
  /// [room] — the Matrix room to read from.
  ///
  /// Returns a [MurmrEvent] populated from the room's current state.
  factory MurmrEvent.fromRoom(Room room) => _eventFromRoom(room);
}
