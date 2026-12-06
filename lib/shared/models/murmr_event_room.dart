part of 'murmr_event.dart';

// Turning a Matrix room into a [MurmrEvent]: state-event parsing, participant
// merging and organiser resolution.

MurmrEvent _eventFromRoom(Room room) {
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
    endDate = DateTime.fromMillisecondsSinceEpoch(murmrJson['endDate'] as int);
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

extension MurmrEventOrganisers on MurmrEvent {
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
}
