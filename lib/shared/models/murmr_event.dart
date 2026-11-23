import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/models/murmr_location.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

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

  /// Serialises this event to a JSON-compatible map for storage as a Matrix
  /// state event (`coop.murmr.event`).
  ///
  /// All three participant lists ([invitedUsers], [acceptedUsers],
  /// [declinedUsers]) are included as full [MurmrProfile] objects so that
  /// external readers of the state event (e.g. the Next.js website) can
  /// display RSVP status and source platform without performing separate
  /// Matrix membership lookups.
  ///
  /// Note: Matrix room membership remains the authoritative source of truth
  /// for RSVP status. These lists are a snapshot at the time [toJson] is
  /// called and may lag behind live membership changes.
  ///
  /// Returns a [Map] suitable for passing to [Client.setRoomStateWithKey] or
  /// [Client.createRoom]'s `initialState`.
  Map<String, Object?> toJson() {
    return {
      'version': 1,
      'title': title,
      'description': description,
      'location': location?.toJson(),
      'startDate': startDate?.millisecondsSinceEpoch,
      'startTime': startTime == null
          ? null
          : {'hour': startTime?.hour, 'minute': startTime?.minute},
      'endDate': endDate?.millisecondsSinceEpoch,
      'endTime': endTime == null
          ? null
          : {'hour': endTime?.hour, 'minute': endTime?.minute},
      'hasEndTime': hasEndTime,
      'invitedUsers': murmrProfilesToJson(invitedUsers),
      'acceptedUsers': murmrProfilesToJson(acceptedUsers),
      'declinedUsers': murmrProfilesToJson(declinedUsers),
      'linkUrl': linkUrl,
      'linkLabel': linkLabel,
      'rsvpVisibility': rsvpVisibility,
      'organisers': organisers,
    };
  }

  /// Serialises the intentionally-public subset of this event for external
  /// (web RSVP / public-link) consumption: title, schedule, location, and an
  /// aggregate RSVP count — never the invitee, accepted, or declined lists.
  ///
  /// Returns a [Map] suitable for [Client.setRoomStateWithKey] at
  /// [eventExternalSummaryStateEventType]. See that constant's dartdoc for why
  /// this is a data-minimisation measure rather than a hard access boundary.
  Map<String, Object?> toExternalSummaryJson() {
    return {
      'version': 1,
      'title': title,
      'location': location?.toJson(),
      'startDate': startDate?.millisecondsSinceEpoch,
      'startTime': startTime == null
          ? null
          : {'hour': startTime?.hour, 'minute': startTime?.minute},
      'endDate': endDate?.millisecondsSinceEpoch,
      'endTime': endTime == null
          ? null
          : {'hour': endTime?.hour, 'minute': endTime?.minute},
      'hasEndTime': hasEndTime,
      'rsvpCount': acceptedUsers.length,
    };
  }

  /// Serialises [isPubliclyShared] for the dedicated
  /// [eventPublicLinkStateEventType] state event.
  ///
  /// Used by [MurmrEventActions.sendEvent] to write the organiser's
  /// creation-time choice into `initialState`. Kept in sync manually with
  /// the literal map built by `MurmrEventActions.setPublicLinkEnabled`,
  /// which has no [MurmrEvent] in scope.
  Map<String, Object?> toPublicLinkJson() {
    return {'version': 1, 'enabled': isPubliclyShared};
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
  factory MurmrEvent.fromJson(Map<String, Object?> json) {
    final startTimeJson = json['startTime'] as Map<String, Object?>?;
    final endTimeJson = json['endTime'] as Map<String, Object?>?;

    return MurmrEvent(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      location: json['location'] is Map
          ? MurmrLocation.fromJson(
              Map<String, Object?>.from(json['location'] as Map),
            )
          : null,
      startDate: json['startDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['startDate'] as int)
          : null,
      startTime: startTimeJson != null
          ? TimeOfDay(
              hour: startTimeJson['hour'] as int,
              minute: startTimeJson['minute'] as int,
            )
          : null,
      endDate: json['endDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['endDate'] as int)
          : null,
      endTime: endTimeJson != null
          ? TimeOfDay(
              hour: endTimeJson['hour'] as int,
              minute: endTimeJson['minute'] as int,
            )
          : null,
      hasEndTime: json['hasEndTime'] as bool? ?? false,
      invitedUsers: murmrProfilesFromJson(json['invitedUsers']),
      acceptedUsers: murmrProfilesFromJson(json['acceptedUsers']),
      declinedUsers: murmrProfilesFromJson(json['declinedUsers']),
      linkUrl: json['linkUrl'] as String? ?? '',
      linkLabel: json['linkLabel'] as String? ?? '',
      rsvpVisibility: json['rsvpVisibility'] as bool? ?? true,
      organisers:
          (json['organisers'] as List<Object?>?)
              ?.whereType<String>()
              .toList() ??
          [],
    );
  }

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

  /// Display names for all organisers.
  ///
  /// Searches [acceptedUsers], [invitedUsers], and [declinedUsers] for a
  /// [MurmrProfile] matching the organiser's Matrix user ID. Falls back to
  /// extracting the localpart from the Matrix ID (e.g. `@alice:murmr.coop`
  /// → `alice`) when no matching profile is found.
  ///
  /// Returns a [List<String>] with one entry per organiser.
  List<String> get organiserNames {
    final allProfiles = [...acceptedUsers, ...invitedUsers, ...declinedUsers];
    return organisers.map((id) {
      try {
        return allProfiles.firstWhere((p) => p.matrixUserId == id).displayName;
      } catch (_) {
        // Extract localpart: @alice:murmr.coop → alice.
        return id.startsWith('@') ? id.substring(1).split(':').first : id;
      }
    }).toList();
  }

  /// [MurmrProfile] objects for all organisers.
  ///
  /// Searches [acceptedUsers], [invitedUsers], and [declinedUsers] for a real
  /// [MurmrProfile] matching each organiser's Matrix user ID. Falls back to a
  /// minimal synthetic profile (localpart as display name) when none is found —
  /// e.g. for rooms fetched before the organiser's membership synced locally.
  ///
  /// Returns a [List<MurmrProfile>] with one entry per organiser.
  List<MurmrProfile> get organiserProfiles {
    final allProfiles = [...acceptedUsers, ...invitedUsers, ...declinedUsers];
    return organisers.map((id) {
      try {
        return allProfiles.firstWhere((p) => p.matrixUserId == id);
      } catch (_) {
        final displayName = id.startsWith('@')
            ? id.substring(1).split(':').first
            : id;
        return MurmrProfile(
          identities: [
            MurmrIdentity(
              source: MurmrIdentitySource.matrix,
              matrixUserId: id,
              displayName: displayName,
              rsvpStatus: RsvpStatus.accepted,
            ),
          ],
        );
      }
    }).toList();
  }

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
  factory MurmrEvent.fromRoom(Room room) {
    /// Custom murmr state — read first, as updateEvent only writes here.
    final murmrState = room.getState(eventRoomType, eventDetailsStateEventType);

    /// Public-link opt-in flag — its own dedicated state event, see
    /// [eventPublicLinkStateEventType].
    final publicLinkState = room.getState(
      eventRoomType,
      eventPublicLinkStateEventType,
    );
    final isPubliclyShared =
        publicLinkState?.content['enabled'] as bool? ?? false;

    Map<String, Object?> murmrJson = {};

    if (murmrState != null) {
      murmrJson = Map<String, Object?>.from(murmrState.content);
    }

    /// Prefer title/description from the murmr state event (updated by
    /// updateEvent). Fall back to room.name / room.topic for rooms that
    /// pre-date this field being written, or where the state hasn't synced yet.
    final title = murmrJson['title'] as String? ?? room.name;
    final description = murmrJson['description'] as String? ?? room.topic;

    /// --- Parse dates
    DateTime? startDate;
    DateTime? endDate;

    if (murmrJson['startDate'] != null) {
      startDate = DateTime.fromMillisecondsSinceEpoch(
        murmrJson['startDate'] as int,
      );
    }

    if (murmrJson['endDate'] != null) {
      endDate = DateTime.fromMillisecondsSinceEpoch(
        murmrJson['endDate'] as int,
      );
    }

    /// --- Parse times
    TimeOfDay? startTime;
    TimeOfDay? endTime;

    final startTimeJson = murmrJson['startTime'] as Map<String, Object?>?;
    final endTimeJson = murmrJson['endTime'] as Map<String, Object?>?;

    if (startTimeJson != null) {
      startTime = TimeOfDay(
        hour: startTimeJson['hour'] as int,
        minute: startTimeJson['minute'] as int,
      );
    }

    if (endTimeJson != null) {
      endTime = TimeOfDay(
        hour: endTimeJson['hour'] as int,
        minute: endTimeJson['minute'] as int,
      );
    }

    /// --- Parse location
    final MurmrLocation? location = murmrJson['location'] is Map
        ? MurmrLocation.fromJson(
            Map<String, Object?>.from(murmrJson['location'] as Map),
          )
        : null;

    /// --- Build a flat list of all identities from both sources.
    final allIdentities = <MurmrIdentity>[];

    /// 1. Matrix room membership covers native Matrix users and mautrix bridge
    ///    ghost accounts (WhatsApp, Instagram).
    ///    The hookshot bot is excluded — it lives in the room to write state
    ///    events but should never appear in participant lists.
    // Include Membership.leave so users who declined (left the room) are
    // correctly surfaced as declined rather than disappearing from the list.
    for (final member in room.getParticipants([
      Membership.join,
      Membership.invite,
      Membership.knock,
      Membership.leave,
    ])) {
      if (member.id == externalInviteBotId) continue;
      final identity = MurmrIdentity.fromRoomMember(member);
      if (identity != null) allIdentities.add(identity);
    }

    /// 2. `coop.murmr.event.external_rsvp` state events are written by the invite
    ///    bot for web RSVPs from the Next.js site.  Each state event uses the
    ///    invitee's phone number (or a UUID) as its state_key.  The empty
    ///    state_key ("") is the seed/init entry written at room creation and
    ///    carries no RSVP data — skip it.
    final externalStates = room.states[rsvpStateEventType] ?? {};
    for (final entry in externalStates.entries) {
      if (entry.key.isEmpty) continue; // skip the init seed event
      final event = entry.value;
      allIdentities.add(
        MurmrIdentity.fromExternalRsvpContent(
          Map<String, Object?>.from(event.content),
        ),
      );
    }

    /// 3. Surface phone-only contacts stored in the state event JSON.
    ///    These are device contacts invited without a Matrix account — they
    ///    never appear in Matrix membership, so they are lost without this step.
    ///    Skip any phone number already covered by a Matrix/bridge identity,
    ///    which is authoritative and will be merged correctly by mergeIdentities.
    final coveredPhones = allIdentities
        .where((i) => i.phoneNumber != null)
        .map((i) => i.phoneNumber!)
        .toSet();

    final storedLists = [
      ...murmrProfilesFromJson(murmrJson['invitedUsers']),
      ...murmrProfilesFromJson(murmrJson['acceptedUsers']),
      ...murmrProfilesFromJson(murmrJson['declinedUsers']),
    ];
    for (final profile in storedLists) {
      for (final identity in profile.identities) {
        if (identity.source != MurmrIdentitySource.phone) continue;
        final phone = identity.phoneNumber;
        if (phone != null && coveredPhones.contains(phone)) continue;
        allIdentities.add(identity);
        if (phone != null) coveredPhones.add(phone);
      }
    }

    /// 4. Merge by phone number, then split by resolved RSVP status.
    final profiles = MurmrProfile.mergeIdentities(allIdentities);

    final invitedUsers = profiles
        .where((p) => p.rsvpStatus == RsvpStatus.pending)
        .toList();
    final acceptedUsers = profiles
        .where((p) => p.rsvpStatus == RsvpStatus.accepted)
        .toList();
    final declinedUsers = profiles
        .where((p) => p.rsvpStatus == RsvpStatus.declined)
        .toList();

    return MurmrEvent(
      title: title,
      description: description,
      location: location,
      startDate: startDate,
      startTime: startTime,
      endDate: endDate,
      endTime: endTime,
      hasEndTime: murmrJson['hasEndTime'] as bool? ?? false,
      invitedUsers: invitedUsers,
      acceptedUsers: acceptedUsers,
      declinedUsers: declinedUsers,
      linkUrl: murmrJson['linkUrl'] as String? ?? '',
      linkLabel: murmrJson['linkLabel'] as String? ?? '',
      rsvpVisibility: murmrJson['rsvpVisibility'] as bool? ?? true,
      isPubliclyShared: isPubliclyShared,
      // Read organisers from the state event; fall back to the room creator
      // for rooms written before this field was introduced.
      organisers: () {
        final raw = murmrJson['organisers'] as List<Object?>?;
        if (raw != null && raw.isNotEmpty) {
          return raw.whereType<String>().toList();
        }
        final creator =
            room.getState('m.room.create')?.content['creator'] as String?;
        return creator != null && creator != externalInviteBotId
            ? [creator]
            : <String>[];
      }(),
    );
  }
}
