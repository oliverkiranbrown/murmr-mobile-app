import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';

/// Returns "Day X of N" if [event] is multi-day and [selectedDate] falls
/// within its range, otherwise `null`.
///
/// [event] — the event to inspect.
/// [selectedDate] — the currently-selected date in the home feed.
///
/// Returns `null` when [event.endDate] is null, equals [event.startDate], or
/// when [selectedDate] is outside the event's date range.
String? multiDayLabel(MurmrEvent event, DateTime selectedDate) {
  final start = event.startDate;
  final end = event.endDate;
  if (start == null || end == null) return null;
  final startDay = DateTime(start.year, start.month, start.day);
  final endDay = DateTime(end.year, end.month, end.day);
  if (!endDay.isAfter(startDay)) return null;
  final sel = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
  final x = sel.difference(startDay).inDays + 1;
  final n = endDay.difference(startDay).inDays + 1;
  // Hide badge when selected date falls outside the event's range.
  if (x < 1 || x > n) return null;
  return 'Day $x of $n';
}

/// Formats event start date and time into a compact single-line string.
///
/// Examples: "Fri 20 Jun · 7PM → 10PM", "Fri 20 Jun", "7PM → 10PM", "TBD".
///
/// [event] — the event whose time to format.
///
/// Returns a string combining the short date and time range, omitting
/// whichever parts are absent.
String compactEventTime(MurmrEvent event) {
  const shortWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final date = event.startDate;
  final timeStr = DateFormatter.formatTimeRange(
    event.startTime,
    event.endTime,
    event.hasEndTime,
  );

  if (date == null) return timeStr;

  final weekday = shortWeekdays[date.weekday - 1];
  final month = shortMonths[date.month - 1];
  final dateStr = '$weekday ${date.day} $month';

  if (event.startTime == null) return dateStr;
  return '$dateStr · $timeStr';
}
