import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/models/murmr_location.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

final eventDraftProvider =
    NotifierProvider.autoDispose<EventDraftNotifier, MurmrEvent>(
      EventDraftNotifier.new,
    );

class EventDraftNotifier extends Notifier<MurmrEvent> {
  MurmrEvent? _initialEvent;

  void setInitialEvent(MurmrEvent event) {
    _initialEvent = event;
  }

  @override
  MurmrEvent build() {
    if (_initialEvent != null) {
      return _initialEvent!.copyWith();
    }
    return const MurmrEvent();
  }

  // -----------------------
  // Metadata
  // -----------------------

  void setTitle(String value) {
    state = state.copyWith(title: value);
  }

  void setDescription(String value) {
    state = state.copyWith(description: value);
  }

  /// Updates the location of the draft event.
  ///
  /// [value] — the selected [MurmrLocation], or `null` to clear the location.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setLocation(MurmrLocation? value) {
    state = state.copyWith(location: value);
  }

  // -----------------------
  // Link
  // -----------------------

  /// Updates the external link URL of the draft event.
  ///
  /// [value] — the URL string, or empty string to clear.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setLinkUrl(String value) {
    state = state.copyWith(linkUrl: value);
  }

  /// Updates the display label for the external link.
  ///
  /// [value] — the label string, or empty string to clear.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setLinkLabel(String value) {
    state = state.copyWith(linkLabel: value);
  }

  // -----------------------
  // Dates
  // -----------------------

  void setStartDate(DateTime value) {
    state = state.copyWith(startDate: value);
  }

  void setStartTime(TimeOfDay value) {
    state = state.copyWith(startTime: value);
  }

  void setEndDate(DateTime value) {
    state = state.copyWith(endDate: value);
  }

  void setEndTime(TimeOfDay value) {
    state = state.copyWith(endTime: value);
  }

  void toggleEndTime() {
    state = state.copyWith(hasEndTime: !state.hasEndTime);
  }

  // -----------------------
  // Invited users
  // -----------------------

  /// Toggles [profile] in the invite list.
  ///
  /// [profile] — a [MurmrProfile] from the contact picker.
  ///
  /// If the profile is already in the list (matched via [MurmrProfile.==]),
  /// it is removed; otherwise it is appended.
  void toggleInvite(MurmrProfile profile) {
    final exists = state.invitedUsers.any((p) => p == profile);
    if (exists) {
      state = state.copyWith(
        invitedUsers: state.invitedUsers.where((p) => p != profile).toList(),
      );
    } else {
      state = state.copyWith(invitedUsers: [...state.invitedUsers, profile]);
    }
  }

  /// Toggles all members of [group] in the invite list.
  ///
  /// If **any** member of [group] is currently in [invitedUsers], removes all
  /// of them (the group is considered "selected" and this is a deselect).
  /// Otherwise, adds all group members not yet invited (bulk-invite).
  ///
  /// [group] is the [FriendGroup] to toggle.
  ///
  /// Individual members remain separately toggleable via [toggleInvite] after
  /// a group has been selected.
  void toggleInviteGroup(FriendGroup group) {
    // Mirror the UI check: a group is "selected" only when every member is
    // invited, so tapping it deselects (removes all). If some or none are
    // invited, tapping selects (adds the missing members).
    final allInvited =
        group.members.isNotEmpty &&
        group.members.every((m) => state.invitedUsers.contains(m));

    if (allInvited) {
      // Deselect: remove every group member that is currently invited.
      state = state.copyWith(
        invitedUsers: state.invitedUsers
            .where((u) => !group.members.contains(u))
            .toList(),
      );
    } else {
      // Select: add all group members not yet in the list.
      final updated = List<MurmrProfile>.from(state.invitedUsers);
      for (final member in group.members) {
        if (!updated.contains(member)) updated.add(member);
      }
      state = state.copyWith(invitedUsers: updated);
    }
  }

  /// Removes [profile] from the invite list.
  ///
  /// Used by the invited-users list UI to deselect an already-invited
  /// [MurmrProfile]. Matches by [MurmrProfile.matrixUserId] if available,
  /// otherwise by [MurmrProfile.phoneNumber].
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void removeInvite(MurmrProfile profile) {
    state = state.copyWith(
      invitedUsers: state.invitedUsers.where((p) {
        final id = profile.matrixUserId ?? profile.phoneNumber;
        if (id == null) return p != profile;
        return p.matrixUserId != id && p.phoneNumber != id;
      }).toList(),
    );
  }

  /// Sets whether attendees can see the full RSVP breakdown.
  ///
  /// [value] — `true` (default) makes the breakdown visible to all joined
  /// members; `false` restricts it to the organiser only.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setRsvpVisibility(bool value) {
    state = state.copyWith(rsvpVisibility: value);
  }

  /// Sets whether this event will have a public, unauthenticated web link.
  ///
  /// Only meaningful during event creation, before [MurmrEventActions.sendEvent]
  /// writes the draft's [MurmrEvent.isPubliclyShared] into `initialState` —
  /// see [MurmrEvent.toPublicLinkJson]. For an existing event, this flag is
  /// changed via the standalone `MurmrEventActions.setPublicLinkEnabled` on
  /// the event's own screen instead, not through this draft.
  ///
  /// [value] — `false` (default) keeps the event link-free.
  ///
  /// Side effect: updates [state] and triggers a UI rebuild.
  void setPublicLinkEnabled(bool value) {
    state = state.copyWith(isPubliclyShared: value);
  }

  /// Reset entire event form
  void reset() {
    state = const MurmrEvent();
  }
}
