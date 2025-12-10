/// Utility class to print out dates. 
class DateFormatter {
  /// Example: "Monday 11th September"
  static String full(DateTime date) {
    final weekday = _weekdayName(date.weekday);
    final day = date.day;
    final month = _monthName(date.month);

    return "$weekday $day${_ordinalSuffix(day)} $month";
  }

  /// Example: "Sunday 22nd Nov"
  static String shortMonth(DateTime date) {
    final weekday = _weekdayName(date.weekday);
    final day = date.day;
    final month = _shortMonthName(date.month);

    return "$weekday $day${_ordinalSuffix(day)} $month";
  }

  static String homeViewDate(DateTime date) {
    final DateTime today = DateTime.now();
    final DateTime yesterday = today.subtract(Duration(days: 1));
    final DateTime tomorrow = today.add(Duration(days: 1));

    if (_isSameDay(date, today) == true) return 'Today';
    if (_isSameDay(date, yesterday) == true) return 'Yesterday';
    if (_isSameDay(date, tomorrow) == true) return 'Tomorrow';
    return full(date);
  }

  // --------------------------
  // Internal helpers below
  // --------------------------

  static String _weekdayName(int weekday) {
    const names = [
      'Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday',
    ];
    return names[weekday - 1];
  }

  static String _monthName(int month) {
    const names = [
      'January','February','March','April','May','June',
      'July','August','September','October','November','December'
    ];
    return names[month - 1];
  }

  static String _shortMonthName(int month) {
    const names = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return names[month - 1];
  }

  static String _ordinalSuffix(int day) {
    if (day >= 11 && day <= 13) return "th"; // special case

    switch (day % 10) {
      case 1:
        return "st";
      case 2:
        return "nd";
      case 3:
        return "rd";
      default:
        return "th";
    }
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
