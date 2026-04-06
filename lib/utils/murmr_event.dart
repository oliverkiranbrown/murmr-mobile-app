import 'package:hudl_mobile_app/utils/murmr_location.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

/// Sentinel value used by [MurmrEvent.copyWith] to distinguish "keep current
/// value (even if null)" from "set to a new value".
const _sentinel = Object();

/// Serialises a list of [Profile] objects to a JSON-compatible list of maps.
///
/// Each profile is stored as `{userId, displayName, avatarUrl}` so that
/// external readers of the state event can display user info without
/// additional Matrix API calls.
List<Map<String, Object?>> _profilesToJson(List<Profile> profiles) {
  return profiles
      .map(
        (p) => {
          'userId': p.userId,
          'displayName': p.displayName,
          'avatarUrl': p.avatarUrl?.toString(),
        },
      )
      .toList();
}

/// Deserialises a list of [Profile] objects from a JSON list produced by
/// [_profilesToJson].
///
/// Unknown or malformed entries are silently skipped.
List<Profile> _profilesFromJson(Object? json) {
  if (json is! List) return [];
  return json.whereType<Map>().map((item) {
    final map = Map<String, Object?>.from(item);
    final avatarRaw = map['avatarUrl'] as String?;
    return Profile(
      userId: map['userId'] as String? ?? '',
      displayName: map['displayName'] as String?,
      avatarUrl: avatarRaw != null ? Uri.tryParse(avatarRaw) : null,
    );
  }).toList();
}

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
/// room membership in [MurmrEvent.fromRoom] and never written to the state
/// event JSON.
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

  /// Users with a pending invite (`Membership.invite`) who have not yet
  /// responded.
  ///
  /// In draft mode this field holds the full selection of users to invite.
  /// After [MurmrEvent.fromRoom], it contains only users still pending.
  final List<Profile> invitedUsers;

  /// Users who have accepted the invite (`Membership.join`).
  ///
  /// Populated by [MurmrEvent.fromRoom] from live Matrix membership. Also
  /// serialised to JSON by [toJson] so external readers (e.g. the Next.js
  /// website) can display RSVP status without separate membership lookups.
  /// Matrix room membership remains the authoritative source of truth.
  final List<Profile> acceptedUsers;

  /// Users who have declined the invite (`Membership.leave`).
  ///
  /// Populated by [MurmrEvent.fromRoom] from live Matrix membership. Also
  /// serialised to JSON by [toJson] so external readers (e.g. the Next.js
  /// website) can display RSVP status without separate membership lookups.
  /// Matrix room membership remains the authoritative source of truth.
  final List<Profile> declinedUsers;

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
    List<Profile>? invitedUsers,
    List<Profile>? acceptedUsers,
    List<Profile>? declinedUsers,
    String? linkUrl,
    String? linkLabel,
    bool? rsvpVisibility,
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
    );
  }

  /// Serialises this event to a JSON-compatible map for storage as a Matrix
  /// state event (`coop.murmr.event`).
  ///
  /// All three participant lists ([invitedUsers], [acceptedUsers],
  /// [declinedUsers]) are included as full profile objects (userId,
  /// displayName, avatarUrl) so that external readers of the state event
  /// (e.g. the Next.js website) can display RSVP status without performing
  /// separate Matrix membership lookups.
  ///
  /// Note: Matrix room membership remains the authoritative source of truth
  /// for RSVP status. These lists are a snapshot at the time [toJson] is
  /// called and may lag behind live membership changes.
  ///
  /// Returns a [Map] suitable for passing to [Client.setRoomStateWithKey] or
  /// [Client.createRoom]'s `initialState`.
  Map<String, Object?> toJson() {
    return {
      "version": 1,
      "title": title,
      "description": description,
      "location": location?.toJson(),
      "startDate": startDate?.millisecondsSinceEpoch,
      "startTime": startTime == null
          ? null
          : {"hour": startTime?.hour, "minute": startTime?.minute},
      "endDate": endDate?.millisecondsSinceEpoch,
      "endTime": endTime == null
          ? null
          : {"hour": endTime?.hour, "minute": endTime?.minute},
      "hasEndTime": hasEndTime,
      "invitedUsers": _profilesToJson(invitedUsers),
      "acceptedUsers": _profilesToJson(acceptedUsers),
      "declinedUsers": _profilesToJson(declinedUsers),
      "linkUrl": linkUrl,
      "linkLabel": linkLabel,
      "rsvpVisibility": rsvpVisibility,
    };
  }

  /// Deserialises a [MurmrEvent] from a JSON map previously produced by
  /// [toJson].
  ///
  /// [json] — the map to read from. Missing fields default to empty strings,
  /// `null`, `false`, or empty lists as appropriate.
  ///
  /// All three participant lists ([invitedUsers], [acceptedUsers],
  /// [declinedUsers]) are restored from the stored profile objects. When
  /// reading a live room, prefer [MurmrEvent.fromRoom] which derives
  /// membership from authoritative Matrix state.
  ///
  /// Returns a [MurmrEvent] populated from [json].
  factory MurmrEvent.fromJson(Map<String, Object?> json) {
    final startTimeJson = json["startTime"] as Map<String, Object?>?;
    final endTimeJson = json["endTime"] as Map<String, Object?>?;

    return MurmrEvent(
      title: json["title"] as String? ?? '',
      description: json["description"] as String? ?? '',
      location: json["location"] is Map
          ? MurmrLocation.fromJson(
              Map<String, Object?>.from(json["location"] as Map),
            )
          : null,
      startDate: json["startDate"] != null
          ? DateTime.fromMillisecondsSinceEpoch(json["startDate"] as int)
          : null,
      startTime: startTimeJson != null
          ? TimeOfDay(
              hour: startTimeJson["hour"] as int,
              minute: startTimeJson["minute"] as int,
            )
          : null,
      endDate: json["endDate"] != null
          ? DateTime.fromMillisecondsSinceEpoch(json["endDate"] as int)
          : null,
      endTime: endTimeJson != null
          ? TimeOfDay(
              hour: endTimeJson["hour"] as int,
              minute: endTimeJson["minute"] as int,
            )
          : null,
      hasEndTime: json["hasEndTime"] as bool? ?? false,
      invitedUsers: _profilesFromJson(json["invitedUsers"]),
      acceptedUsers: _profilesFromJson(json["acceptedUsers"]),
      declinedUsers: _profilesFromJson(json["declinedUsers"]),
      linkUrl: json["linkUrl"] as String? ?? '',
      linkLabel: json["linkLabel"] as String? ?? '',
      rsvpVisibility: json["rsvpVisibility"] as bool? ?? true,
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
      if (invitedUsers[i].userId != other.invitedUsers[i].userId) return false;
    }
    if (acceptedUsers.length != other.acceptedUsers.length) return false;
    for (int i = 0; i < acceptedUsers.length; i++) {
      if (acceptedUsers[i].userId != other.acceptedUsers[i].userId) {
        return false;
      }
    }
    if (declinedUsers.length != other.declinedUsers.length) return false;
    for (int i = 0; i < declinedUsers.length; i++) {
      if (declinedUsers[i].userId != other.declinedUsers[i].userId) {
        return false;
      }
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
    Object.hashAll(invitedUsers.map((p) => p.userId)),
    Object.hashAll(acceptedUsers.map((p) => p.userId)),
    Object.hashAll(declinedUsers.map((p) => p.userId)),
  );

  /// Constructs a [MurmrEvent] from the state events of a Matrix [room] of
  /// type `coop.murmr.event`.
  ///
  /// Reads the custom `coop.murmr.event` state event for structured metadata
  /// (dates, times, location, rsvpVisibility). Falls back to [Room.name] /
  /// [Room.topic] for title and description if the custom state event is absent.
  ///
  /// Membership is split into three lists:
  /// - [invitedUsers] — pending invites (`Membership.invite`)
  /// - [acceptedUsers] — joined members (`Membership.join`)
  /// - [declinedUsers] — users who left (`Membership.leave`)
  ///
  /// [room] — the Matrix room to read from.
  ///
  /// Returns a [MurmrEvent] populated from the room's current state.
  factory MurmrEvent.fromRoom(Room room) {
    /// Custom murmr state — read first, as updateEvent only writes here.
    final murmrState = room.getState(
      "coop.murmr.event",
      "coop.murmr.event.type",
    );

    Map<String, Object?> murmrJson = {};

    if (murmrState != null) {
      murmrJson = Map<String, Object?>.from(murmrState.content);
    }

    /// Prefer title/description from the murmr state event (updated by
    /// updateEvent). Fall back to room.name / room.topic for rooms that
    /// pre-date this field being written, or where the state hasn't synced yet.
    final title = murmrJson["title"] as String? ?? room.name;
    final description = murmrJson["description"] as String? ?? room.topic;

    /// --- Parse dates
    DateTime? startDate;
    DateTime? endDate;

    if (murmrJson["startDate"] != null) {
      startDate = DateTime.fromMillisecondsSinceEpoch(
        murmrJson["startDate"] as int,
      );
    }

    if (murmrJson["endDate"] != null) {
      endDate = DateTime.fromMillisecondsSinceEpoch(
        murmrJson["endDate"] as int,
      );
    }

    /// --- Parse times
    TimeOfDay? startTime;
    TimeOfDay? endTime;

    final startTimeJson = murmrJson["startTime"] as Map<String, Object?>?;
    final endTimeJson = murmrJson["endTime"] as Map<String, Object?>?;

    if (startTimeJson != null) {
      startTime = TimeOfDay(
        hour: startTimeJson["hour"] as int,
        minute: startTimeJson["minute"] as int,
      );
    }

    if (endTimeJson != null) {
      endTime = TimeOfDay(
        hour: endTimeJson["hour"] as int,
        minute: endTimeJson["minute"] as int,
      );
    }

    /// --- Parse location
    final MurmrLocation? location = murmrJson["location"] is Map
        ? MurmrLocation.fromJson(
            Map<String, Object?>.from(murmrJson["location"] as Map),
          )
        : null;

    /// --- Categorise participants by membership status.
    ///
    /// invitedUsers  = pending (Membership.invite)
    /// acceptedUsers = joined  (Membership.join)
    /// declinedUsers = left    (Membership.leave)
    final invitedUsers = <Profile>[];
    final acceptedUsers = <Profile>[];
    final declinedUsers = <Profile>[];

    for (final member in room.getParticipants()) {
      final profile = Profile(
        displayName: member.displayName,
        avatarUrl: member.avatarUrl,
        userId: member.id,
      );
      switch (member.membership) {
        case Membership.invite:
          invitedUsers.add(profile);
        case Membership.join:
          acceptedUsers.add(profile);
        case Membership.leave:
          declinedUsers.add(profile);
        default:
          break;
      }
    }

    return MurmrEvent(
      title: title,
      description: description,
      location: location,
      startDate: startDate,
      startTime: startTime,
      endDate: endDate,
      endTime: endTime,
      hasEndTime: murmrJson["hasEndTime"] as bool? ?? false,
      invitedUsers: invitedUsers,
      acceptedUsers: acceptedUsers,
      declinedUsers: declinedUsers,
      linkUrl: murmrJson["linkUrl"] as String? ?? '',
      linkLabel: murmrJson["linkLabel"] as String? ?? '',
      rsvpVisibility: murmrJson["rsvpVisibility"] as bool? ?? true,
    );
  }
}
