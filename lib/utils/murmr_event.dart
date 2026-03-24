import 'package:hudl_mobile_app/utils/profile_id_map.dart';
import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

const murmrEventStateType = "coop.murmr.event";
class MurmrEvent {
  final String title;
  final String description;
  /// TOOD: make this a proper location
  final String location;

  final DateTime? startDate;
  final TimeOfDay? startTime;

  final DateTime? endDate;
  final TimeOfDay? endTime;

  final bool hasEndTime;

  final List<Profile> invitedUsers;

  const MurmrEvent({
    this.title = '',
    this.description = '',
    this.location = '',
    this.startDate,
    this.startTime,
    this.endDate,
    this.endTime,
    this.hasEndTime = false,
    this.invitedUsers = const [],
  });

  MurmrEvent copyWith({
    String? title,
    String? description,
    String? location,
    DateTime? startDate,
    TimeOfDay? startTime,
    DateTime? endDate,
    TimeOfDay? endTime,
    bool? hasEndTime,
    List<Profile>? invitedUsers,
  }) {
    return MurmrEvent(
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      startDate: startDate ?? this.startDate,
      startTime: startTime ?? this.startTime,
      endDate: endDate ?? this.endDate,
      endTime: endTime ?? this.endTime,
      hasEndTime: hasEndTime ?? this.hasEndTime,
      invitedUsers: invitedUsers ?? this.invitedUsers,
    );
  }

  /// --- Method to export event to JSON object
  Map<String, Object?> toJson() {
    return {
      "version": 1,
      "title": title,
      "description": description,
      "location": location,
      "startDate": startDate?.millisecondsSinceEpoch,
      "startTime": startTime == null
        ? null
        : {
            "hour": startTime?.hour,
            "minute": startTime?.minute
          },
      "endDate": endDate?.millisecondsSinceEpoch,
      "endTime": endTime == null
        ? null
        : {
            "hour": endTime?.hour,
            "minute": endTime?.minute
          },
      "hasEndTime": hasEndTime,
      "invitedUsers": profileToIds(invitedUsers),
    };
  }

  factory MurmrEvent.fromJson(Map<String, Object?> json) {

    final startTimeJson = json["startTime"] as Map<String, Object?>?;
    final endTimeJson = json["endTime"] as Map<String, Object?>?;

    return MurmrEvent(
      title: json["title"] as String? ?? '',
      description: json["description"] as String? ?? '',
      location: json["location"] as String? ?? '',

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
    if (invitedUsers.length != other.invitedUsers.length) return false;
    for (int i = 0; i < invitedUsers.length; i++) {
      if (invitedUsers[i].userId != other.invitedUsers[i].userId) return false;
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
        Object.hashAll(invitedUsers.map((p) => p.userId)),
      );

  factory MurmrEvent.fromRoom(Room room) {

    /// --- Custom Murmr state (read first — updateEvent only writes here,
    /// so title/description stored here are always the freshest values).
    final murmrState = room.getState("coop.murmr.event", "coop.murmr.event.type");

    Map<String, Object?> murmrJson = {};

    if (murmrState != null) {
      murmrJson = Map<String, Object?>.from(murmrState.content);
    }

    /// Prefer title/description from the murmr state event content (updated
    /// by updateEvent). Fall back to room.name / room.topic for rooms that
    /// pre-date this field being written, or where the state hasn't synced yet.
    final title = murmrJson["title"] as String?
        ?? room.name;

    final description = murmrJson["description"] as String?
        ?? room.topic;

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

    /// --- Parse invitees from membership
    final invitedUsers = <Profile>[];

    /// TODO: we sometimes get stale membership from this if invited
    for (final member in room.getParticipants()) {
      if (member.membership == Membership.invite ||
          member.membership == Membership.join) {

        invitedUsers.add(
          Profile(
            displayName: member.displayName,
            avatarUrl: member.avatarUrl,
            userId: member.id,
          ),
        );
      }
    }

    return MurmrEvent(
      title: title,
      description: description,
      location: murmrJson["location"] as String? ?? '',
      startDate: startDate,
      startTime: startTime,
      endDate: endDate,
      endTime: endTime,
      hasEndTime: murmrJson["hasEndTime"] as bool? ?? false,
      invitedUsers: invitedUsers,
    );
  }
}