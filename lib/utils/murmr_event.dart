import 'package:matrix/matrix.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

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
}