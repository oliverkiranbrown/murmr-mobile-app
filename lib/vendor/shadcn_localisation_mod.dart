// vendored — do not edit.
//
// A trimmed copy of shadcn_flutter's localisation extension carrying only the
// extra date-formatting helper the compact date picker needs
// ([ShadcnLocalizationsExtensions.formatAbbreviationDateTime]). Everything
// shadcn_flutter already provides is left to shadcn; this file exists only to
// add the one method it lacks. Treat as third-party code and avoid editing it.
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Additional [ShadcnLocalizations] formatting helpers used by the compact
/// date picker.
extension ShadcnLocalizationsExtensions on ShadcnLocalizations {
  /// Formats a [DateTime] into an abbreviated string.
  ///
  /// [showDate] — whether to include the date part (e.g. `3 Jan 2025`).
  /// [showTime] — whether to include the time part.
  /// [showSeconds] — whether to include seconds in the time part.
  /// [use24HourFormat] — whether to use a 24-hour clock for the time part.
  String formatAbbreviationDateTime(
    DateTime dateTime, {
    bool showDate = true,
    bool showTime = true,
    bool showSeconds = false,
    bool use24HourFormat = true,
  }) {
    String result = '';
    if (showDate) {
      result +=
          '${dateTime.day} ${getAbbreviatedMonth(dateTime.month)} ${dateTime.year}';
    }
    if (showTime) {
      if (use24HourFormat) {
        if (result.isNotEmpty) {
          result += ' ';
        }
        result += '${dateTime.hour}:${dateTime.minute}';
        if (showSeconds) {
          result += ':${dateTime.second}';
        }
      } else {
        if (result.isNotEmpty) {
          result += ' ';
        }
        int hour = dateTime.hour;
        if (hour > 12) {
          hour -= 12;
          result += '$hour:${dateTime.minute} $timePM';
        } else {
          result += '$hour:${dateTime.minute} $timeAM';
        }
      }
    }
    return result;
  }

  /// Gets the abbreviated month name for a given month index (1-12).
  String getAbbreviatedMonth(int month) {
    switch (month) {
      case DateTime.january:
        return abbreviatedJanuary;
      case DateTime.february:
        return abbreviatedFebruary;
      case DateTime.march:
        return abbreviatedMarch;
      case DateTime.april:
        return abbreviatedApril;
      case DateTime.may:
        return abbreviatedMay;
      case DateTime.june:
        return abbreviatedJune;
      case DateTime.july:
        return abbreviatedJuly;
      case DateTime.august:
        return abbreviatedAugust;
      case DateTime.september:
        return abbreviatedSeptember;
      case DateTime.october:
        return abbreviatedOctober;
      case DateTime.november:
        return abbreviatedNovember;
      case DateTime.december:
        return abbreviatedDecember;
      default:
        throw ArgumentError.value(month, 'month');
    }
  }
}
