import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart' as shadcn;

/// Utility class to print out dates.
class DateFormatter {
  /// Example: "Monday 11th September"
  static String full(DateTime date) {
    final weekday = _weekdayName(date.weekday);
    final day = date.day;
    final month = _monthName(date.month);

    return '$weekday $day${_ordinalSuffix(day)} $month';
  }

  /// Example: "Sunday 22nd Nov"
  static String shortMonth(DateTime date, bool monthOn) {
    final weekday = _weekdayName(date.weekday);
    final day = date.day;
    final month = _shortMonthName(date.month);
    if (monthOn) {
      return '$weekday $day${_ordinalSuffix(day)} $month';
    } else {
      return '$weekday $day${_ordinalSuffix(day)}';
    }
  }

  /// Utility to format central title on [HomeScreen].
  static String homeViewDate(DateTime date, TimeView view, bool viewMonth) {
    final DateTime today = DateTime.now();

    /// User selected day view on [HomeScreen]
    if (view == TimeView.day) {
      final DateTime yesterday = today.subtract(Duration(days: 1));
      final DateTime tomorrow = today.add(Duration(days: 1));

      if (_isSameDay(date, today) == true) return 'Today';
      if (_isSameDay(date, yesterday) == true) return 'Yesterday';
      if (_isSameDay(date, tomorrow) == true) return 'Tomorrow';
      return shortMonth(date, viewMonth);

      /// User selected week view on [HomeScreen]
    } else if (view == TimeView.week) {
      /// Compute week difference by comparing the Monday of each week.
      /// Using raw date.difference(today) gives wrong results mid-week because
      /// e.g. "next Monday" is only 5 days away on a Wednesday, which truncates
      /// to 0 weeks instead of 1.
      final DateTime mondayOfDate = mondayOf(date);
      final DateTime mondayOfToday = mondayOf(today);
      final int relativeWeek =
          mondayOfDate.difference(mondayOfToday).inDays ~/ 7;

      if (relativeWeek < -1) {
        return '${relativeWeek * -1} Weeks Ago';
      } else if (relativeWeek == -1) {
        return 'Last Week';
      } else if (relativeWeek == 0) {
        return 'This Week';
      } else if (relativeWeek == 1) {
        return 'Next Week';
      } else {
        return 'In $relativeWeek Weeks';
      }
    } else {
      /// TODO: Some kind of handling for months very far away.
      return _monthName(date.month);
    }
  }

  /// Returns the Monday (start of ISO week) that contains [date].
  ///
  /// Uses ISO weekday numbers where Monday = 1, Sunday = 7. Dart normalises
  /// negative day values across month/year boundaries automatically.
  ///
  /// [date] — any date within the target week.
  /// Returns a [DateTime] at midnight on the Monday of that week.
  static DateTime mondayOf(DateTime date) {
    return DateTime(date.year, date.month, date.day - (date.weekday - 1));
  }

  /// Formats a [shadcn.TimeOfDay] as a compact 12-hour string.
  ///
  /// Omits minutes when they are zero. Examples: 14:00 → "2PM", 14:30 → "2:30PM", 0:00 → "12AM".
  ///
  /// [time] — the time to format.
  /// Returns a compact string like "2PM" or "9:30AM".
  static String formatTime12h(shadcn.TimeOfDay time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final suffix = time.hour < 12 ? 'AM' : 'PM';
    if (time.minute == 0) return '$hour$suffix';
    return '$hour:${time.minute.toString().padLeft(2, '0')}$suffix';
  }

  /// Formats a start time and optional end time as a compact 12-hour range.
  ///
  /// Examples: "2PM", "2PM → 4PM", "9:30AM → 12PM".
  ///
  /// [start] — start time; if `null`, returns "TBD".
  /// [end] — end time; only shown when [hasEnd] is `true` and [end] is non-null.
  /// [hasEnd] — whether the event has an end time.
  static String formatTimeRange(
    shadcn.TimeOfDay? start,
    shadcn.TimeOfDay? end,
    bool hasEnd,
  ) {
    if (start == null) return 'TBD';
    final startStr = formatTime12h(start);
    if (!hasEnd || end == null) return startStr;
    return '$startStr → ${formatTime12h(end)}';
  }

  // --------------------------
  // Internal helpers below
  // --------------------------

  static String _weekdayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[weekday - 1];
  }

  static String _monthName(int month) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return names[month - 1];
  }

  static String _shortMonthName(int month) {
    const names = [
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
    return names[month - 1];
  }

  static String _ordinalSuffix(int day) {
    if (day >= 11 && day <= 13) return 'th'; // special case

    switch (day % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

/// --- Formatting helper
String formatDateTime(DateTime? date, shadcn.TimeOfDay? time) {
  if (date == null) return 'TBD';

  final dateStr = '${date.day}/${date.month}/${date.year}';

  if (time == null) return dateStr;

  final timeStr =
      "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";

  return '$dateStr • $timeStr';
}
