/// The possible time viewing granularities on [HomeScreen].
enum TimeView { day, week, month }

/// Returns true if [startDate] falls within the period defined by [selected]
/// and [view].
///
/// Returns false when [startDate] is null.
bool isDateInPeriod(DateTime? startDate, DateTime selected, TimeView view) {
  if (startDate == null) return false;
  final d = DateTime(startDate.year, startDate.month, startDate.day);
  switch (view) {
    case TimeView.day:
      return d == DateTime(selected.year, selected.month, selected.day);
    case TimeView.week:
      final monday = DateTime(
        selected.year,
        selected.month,
        selected.day - (selected.weekday - 1),
      );
      final sunday = monday.add(const Duration(days: 6));
      return !d.isBefore(monday) && !d.isAfter(sunday);
    case TimeView.month:
      return startDate.year == selected.year &&
          startDate.month == selected.month;
  }
}
