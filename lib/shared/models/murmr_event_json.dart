part of 'murmr_event.dart';

// Reading and writing the `coop.murmr.event` payload. Kept out of the model
// so the shape of an event stays readable on one screen.

MurmrEvent _eventFromJson(Map<String, Object?> json) {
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
        (json['organisers'] as List<Object?>?)?.whereType<String>().toList() ??
        [],
  );
}

extension MurmrEventSerialisation on MurmrEvent {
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
}
