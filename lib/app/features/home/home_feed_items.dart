// The shape of the home feed list and the pure helpers that build it.
//
// Extracted from home_screen.dart so the grouping/filtering rules can be
// read (and tested) without a widget tree around them.
import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';

// ── Flat-list item types ────────────────────────────────────────────────────────────────────────────────

/// Base type for items in the home feed flat list.
sealed class HomeFeedItem {}

/// A section divider shown above a group of events sharing the same calendar day.
final class SectionHeaderItem extends HomeFeedItem {
  SectionHeaderItem(this.label, this.bucketDate);

  /// Human-readable label, e.g. "Today", "Mon 9 Jun".
  final String label;

  /// Midnight on the calendar day this section represents.
  final DateTime bucketDate;
}

/// A single event card row in the feed.
final class EventCardItem extends HomeFeedItem {
  EventCardItem(this.event, this.roomId, this.canEdit, this.hasAccepted);

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;
  final bool hasAccepted;
}

// ── Period filter helpers ────────────────────────────────────────────────────────────────────────────

/// Returns true if [event]'s startDate falls within the period defined by
/// [selected] and [view].
///
/// Events with a null startDate are excluded from all filtered views.
///
/// [event] — the event to test.
/// [selected] — the currently selected date driving the period.
/// [view] — granularity (day / week / month).
bool isInPeriod(MurmrEvent event, DateTime selected, TimeView view) {
  final date = event.startDate;
  if (date == null) return false;
  final d = DateTime(date.year, date.month, date.day);
  switch (view) {
    case TimeView.day:
      return d == DateTime(selected.year, selected.month, selected.day);
    case TimeView.week:
      final monday = DateFormatter.mondayOf(selected);
      final sunday = monday.add(const Duration(days: 6));
      return !d.isBefore(monday) && !d.isAfter(sunday);
    case TimeView.month:
      return date.year == selected.year && date.month == selected.month;
  }
}

/// Returns true if the period defined by [selected] and [view] is entirely
/// before today's date.
///
/// Used to decide whether to gray out event cards in the feed.
///
/// [selected] — the currently selected date.
/// [view] — the time view granularity.
bool isPeriodInThePast(DateTime selected, TimeView view) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  switch (view) {
    case TimeView.day:
      return DateTime(
        selected.year,
        selected.month,
        selected.day,
      ).isBefore(today);
    case TimeView.week:
      final sunday = DateFormatter.mondayOf(
        selected,
      ).add(const Duration(days: 6));
      return sunday.isBefore(today);
    case TimeView.month:
      return selected.year < now.year ||
          (selected.year == now.year && selected.month < now.month);
  }
}

// ── Grouping helper ────────────────────────────────────────────────────────────────────────────────

/// Builds a flat list of [HomeFeedItem]s filtered to the selected period and
/// grouped by calendar day.
///
/// Events outside the selected period or with a null startDate are excluded.
/// Within the period, events are sorted chronologically and grouped into
/// day-level sections regardless of [timeView] (so week/month views still
/// show per-day headers like "Mon 9 Jun").
///
/// [events] — raw provider output tuples (event, roomId, canEdit, hasAccepted).
/// [timeView] — the granularity used to determine the filter period.
/// [sectionKeys] — stable GlobalKey map for section header identity in the ListView.
/// [selectedDate] — the date defining the current filter period.
List<HomeFeedItem> buildHomeFeed(
  List<(MurmrEvent, String, bool, bool)> events,
  TimeView timeView,
  Map<DateTime, GlobalKey> sectionKeys,
  DateTime selectedDate,
) {
  // Filter to the selected period; drop null-date (TBD) events.
  final filtered =
      events.where((e) => isInPeriod(e.$1, selectedDate, timeView)).toList()
        ..sort((a, b) {
          // Combine startDate + startTime into a single DateTime for comparison
          // so that events on the same day are ordered by time of day.
          DateTime toDateTime(MurmrEvent event) {
            final d = event.startDate!;
            final t = event.startTime;
            if (t == null) return d;
            return DateTime(d.year, d.month, d.day, t.hour, t.minute);
          }

          return toDateTime(a.$1).compareTo(toDateTime(b.$1));
        });

  // Always group by calendar day, even in week/month view.
  final groups = <DateTime, List<(MurmrEvent, String, bool, bool)>>{};
  final groupOrder = <DateTime>[];
  for (final item in filtered) {
    final date = item.$1.startDate!;
    final bucket = DateTime(date.year, date.month, date.day);
    if (!groups.containsKey(bucket)) {
      groups[bucket] = [];
      groupOrder.add(bucket);
    }
    groups[bucket]!.add(item);
  }

  // Flatten into [HomeFeedItem] list, registering GlobalKeys for section identity.
  final result = <HomeFeedItem>[];
  for (final bucket in groupOrder) {
    sectionKeys.putIfAbsent(bucket, () => GlobalKey());
    // Day-level label: "Today", "Tomorrow", "Monday 9th Jun", etc.
    final label = DateFormatter.homeViewDate(bucket, TimeView.day, true);
    result.add(SectionHeaderItem(label, bucket));
    for (final item in groups[bucket]!) {
      result.add(EventCardItem(item.$1, item.$2, item.$3, item.$4));
    }
  }
  return result;
}
