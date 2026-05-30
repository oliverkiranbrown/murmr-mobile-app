import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';

enum EventDrawerPage {
  inputDetails,
  inviteUsers,
  confirmation,
  extrernalInvite,
}

/// Controls which page of the event-creation drawer is shown.
final eventCreationPageProvider =
    NotifierProvider<EventCreationPageNotifier, EventDrawerPage>(
      EventCreationPageNotifier.new,
    );

class EventCreationPageNotifier extends Notifier<EventDrawerPage> {
  @override
  EventDrawerPage build() {
    return EventDrawerPage.inputDetails;
  }

  /// Navigates the drawer to [page].
  void goTo(EventDrawerPage page) {
    state = page;
  }
}

/// Data passed from the confirm-event step into the external-invite screen.
///
/// Holds everything the screen needs after the draft event has been reset:
/// the newly created [roomId], the [eventTitle] for the SMS copy, and the
/// list of [invitees] whose profiles have no Matrix account.
class ExternalInviteData {
  /// Creates an [ExternalInviteData].
  const ExternalInviteData({
    required this.roomId,
    required this.eventTitle,
    required this.invitees,
  });

  /// The Matrix room ID of the newly created event room.
  final String roomId;

  /// The event title, used to personalise the SMS invite message.
  final String eventTitle;

  /// Profiles of invitees who could not be reached via Matrix and need an
  /// out-of-app invite (phone SMS, etc.).
  final List<MurmrProfile> invitees;
}

/// Holds the data for the external-invite screen between the confirm step and
/// the screen itself.
///
/// Set to non-null just before navigating to [EventDrawerPage.extrernalInvite],
/// and reset to null when the screen is dismissed.
final externalInviteDataProvider =
    NotifierProvider<ExternalInviteDataNotifier, ExternalInviteData?>(
      ExternalInviteDataNotifier.new,
    );

/// Notifier that stores the in-flight external invite data.
class ExternalInviteDataNotifier extends Notifier<ExternalInviteData?> {
  @override
  ExternalInviteData? build() => null;

  /// Sets the current external invite data.
  void set(ExternalInviteData? data) => state = data;
}
