// chosen state mamangement solution - no more StatefulWidget or setState()
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/time_view.dart';

/// Declare a provider to manage selected day on home page.
///
/// [DayNotifier] is the class defining the logic for updating state.
/// [DateTime] is the type of state which is exposed to the UI.
/// .new is a constructor reference so Riverpod can instantiate DayNotifier when reqired.
/// UI can then 'watch' dayProvider and will rebuild when the date changes.
/// No need for a setState!
final dayProvider = NotifierProvider<DayNotifier, DateTime>(DayNotifier.new);

/// [Notifier] is the base class for a provider with a mutatable state.
/// [DateTime] is the type of state which this notifier changes.
class DayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    /// Set today as the initial state value.
    return DateTime.now();
  }

  /// Helper to move forward a day.
  void nextDay() {
    state = state.add(const Duration(days: 1));
  }

  /// Helper to move backwards a day.
  void previousDay() {
    state = state.subtract(const Duration(days: 1));
  }

  /// Sets [state] directly to [date].
  ///
  /// Used by the home screen's scroll tracker to keep [dayProvider] in sync
  /// with whichever section header is currently visible at the top of the list.
  void setDate(DateTime date) {
    state = date;
  }

  /// Helper to move forward a day.
  void nextWeek() {
    /// TODO: check for sensible values / implement better logic
    state = state.add(const Duration(days: 7));
  }

  /// Helper to move backwards a day.
  void previousWeek() {
    /// TODO: check for sensible values / implement better logic
    state = state.subtract(const Duration(days: 7));
  }

  /// Helper to move forward a day.
  void nextMonth() {
    /// TODO: check for sensible values / implement better logic
    state = state.add(const Duration(days: 29));
  }

  /// Helper to move backwards a day.
  void previousMonth() {
    /// TODO: check for sensible values / implement better logic
    state = state.subtract(const Duration(days: 29));
  }
}

/// Declare a provider to manage selected time-view on home page.
///
/// [TimeViewNotifier] is the class defining the logic for updating state.
/// [TimeView] is the type of state which is exposed to the UI.
final timeViewProvider = NotifierProvider<TimeViewNotifier, TimeView>(
  TimeViewNotifier.new,
);

/// [Notifier] is the base class for a provider with a mutatable state.
/// [DateTime] is the type of state which this notifier changes.
class TimeViewNotifier extends Notifier<TimeView> {
  @override
  TimeView build() {
    /// Set today as the initial state value.
    return TimeView.day;
  }

  /// Helper to move up a view length.
  void cycle() {
    final values = TimeView.values;
    final nextIndex = (state.index + 1) % values.length;
    state = values[nextIndex];
  }

  @override
  String toString() {
    return state.name;
  }
}

/// The possible time viewing granularities.
enum EventView { map, list, timeline }

/// Declare a provider to manage selected time-view on home page.
///
/// [eventViewNotifier] is the class defining the logic for updating state.
/// [EventView] is the type of state which is exposed to the UI.
final eventViewProvider = NotifierProvider<EventViewNotifier, EventView>(
  EventViewNotifier.new,
);

/// [Notifier] is the base class for a provider with a mutatable state.
/// [DateTime] is the type of state which this notifier changes.
class EventViewNotifier extends Notifier<EventView> {
  @override
  EventView build() => EventView.list;

  /// Switches to the map view.
  void setMap() => state = EventView.map;

  /// Switches to the list view.
  void setList() => state = EventView.list;

  /// Switches to the timeline view.
  void setTimeline() => state = EventView.timeline;

  @override
  String toString() {
    return state.name;
  }
}
