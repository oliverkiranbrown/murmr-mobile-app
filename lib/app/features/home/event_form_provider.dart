import 'package:hooks_riverpod/hooks_riverpod.dart';

final endTimeToggleProvider = NotifierProvider<EndTimeToggleNotifier, bool>(EndTimeToggleNotifier.new);

class EndTimeToggleNotifier extends Notifier<bool> {
  @override
  bool build() {
    return false;
  }

  void toggle() {
    state = !state;
  }
}

final startDateProvider = NotifierProvider<StartDateNotifier, DateTime?>(StartDateNotifier.new);

class StartDateNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    return null;
  }

  void set(DateTime date) {
    state = date;
  }
}

final endDateProvider = NotifierProvider<StartDateNotifier, DateTime?>(StartDateNotifier.new);

class EndDateNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    return null;
  }

  void set(DateTime date) {
    state = date;
  }
}