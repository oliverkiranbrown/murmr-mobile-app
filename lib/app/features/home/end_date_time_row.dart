import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_date_picker.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_time_picker.dart';
import 'package:murmr_mobile_app/shared/ui/date_time_row.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Returns true if [a] and [b] fall on the same calendar day.
bool sameCalendarDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return false;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Returns true if [TimeOfDay] [a] is strictly before [b] (hour/minute only).
bool timeIsBefore(shadcn.TimeOfDay a, shadcn.TimeOfDay b) {
  return a.hour < b.hour || (a.hour == b.hour && a.minute < b.minute);
}

/// The optional end-date row of the date/time dialog: an inline validation
/// message above the end date and time pickers.
///
/// Each notifier is owned by the dialog, so edits go straight back to it.
/// [showError] — when true, the "end must be after start" message is shown.
class EndDateTimeRow extends StatelessWidget {
  const EndDateTimeRow({
    super.key,
    required this.startDate,
    required this.startTime,
    required this.endDate,
    required this.endTime,
    required this.showError,
  });

  final ValueNotifier<DateTime?> startDate;
  final ValueNotifier<shadcn.TimeOfDay?> startTime;
  final ValueNotifier<DateTime?> endDate;
  final ValueNotifier<shadcn.TimeOfDay?> endTime;
  final ValueNotifier<bool> showError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        if (showError.value)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'End time must be after start time.',
              style: const TextStyle(fontSize: 12, color: Color(0xFFD93025)),
            ),
          ),
        DateTimeRow(
          label: 'End',
          datePicker: CompactDatePicker(
            value: endDate.value,
            mode: shadcn.PromptMode.dialog,
            // Disable any date before the selected start date.
            stateBuilder: (date) {
              final sd = startDate.value;
              final minDay = sd != null
                  ? DateTime(sd.year, sd.month, sd.day)
                  : DateTime.now();
              return date.isBefore(minDay)
                  ? shadcn.DateState.disabled
                  : shadcn.DateState.enabled;
            },
            onChanged: (v) {
              if (v != null) {
                endDate.value = v;
                // If now on the same day as start, clamp end
                // time so it doesn't sit before start time.
                final st = startTime.value;
                final et = endTime.value;
                if (sameCalendarDay(v, startDate.value) &&
                    st != null &&
                    et != null &&
                    timeIsBefore(et, st)) {
                  endTime.value = st;
                }
              }
            },
            placeholder: const Text('Date'),
          ),
          timePicker: CompactTimePicker(
            value: endTime.value,
            mode: shadcn.PromptMode.dialog,
            onChanged: (v) {
              if (v != null) {
                // If end is on the same day as start, don't
                // allow a time that sits before the start time.
                final st = startTime.value;
                if (sameCalendarDay(endDate.value, startDate.value) &&
                    st != null &&
                    timeIsBefore(v, st)) {
                  endTime.value = st;
                } else {
                  endTime.value = v;
                }
              }
            },
            placeholder: const Text('Time'),
          ),
        ),
      ],
    );
  }
}
