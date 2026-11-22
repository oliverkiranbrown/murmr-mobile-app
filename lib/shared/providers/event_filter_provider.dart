import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Holds an optional set of Matrix user IDs to filter events by.
///
/// When non-null, the home screen shows only events where at least one of the
/// given user IDs is an invitee or attendee. Set via [filterByUsers] from the
/// contacts screen; cleared via [clear].
final eventFilterProvider = NotifierProvider<EventFilterNotifier, Set<String>?>(
  EventFilterNotifier.new,
);

/// Notifier for [eventFilterProvider].
class EventFilterNotifier extends Notifier<Set<String>?> {
  @override
  Set<String>? build() => null;

  /// Sets the filter to show only events involving [userIds].
  void filterByUsers(Set<String> userIds) {
    state = userIds;
  }

  /// Clears the filter so all events are shown.
  void clear() {
    state = null;
  }
}
