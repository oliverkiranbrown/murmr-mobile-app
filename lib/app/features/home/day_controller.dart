// chosen state mamangement solution - no more StatefulWidget or setState()
import 'package:flutter_riverpod/flutter_riverpod.dart'; 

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
}