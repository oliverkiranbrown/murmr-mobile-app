part of 'murmr_event.dart';

/// Sentinel value used by [MurmrEvent.copyWith] to distinguish "keep current
/// value (even if null)" from "set to a new value".
const _sentinel = Object();

/// Derived values and copy-with helpers for [MurmrEvent].
///
/// A part file cannot extend a class body, so this lives as an extension of
/// the same library: [_sentinel] and the private fields stay in reach while
/// the model file itself stops being half documentation and half plumbing.
extension MurmrEventMutations on MurmrEvent {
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
}
