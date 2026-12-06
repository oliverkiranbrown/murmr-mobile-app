import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:murmr_mobile_app/app/features/home/end_date_time_row.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_date_picker.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_time_picker.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/ui/date_time_row.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Modal dialog containing the full date/time pickers and end-time toggle.
///
/// Manages its own local state during editing. On "Done", commits all changes
/// back to the event draft by invoking the provided callbacks.
///
/// [initialDraft] — current event values used to seed the local form state.
/// [onStartDateChanged] — called with the chosen start [DateTime].
/// [onStartTimeChanged] — called with the chosen start [TimeOfDay].
/// [onEndDateChanged] — called with the chosen end [DateTime].
/// [onEndTimeChanged] — called with the chosen end [TimeOfDay].
/// [onToggleEndTime] — called once if the hasEndTime flag changed after editing.
class DateTimeDialog extends HookWidget {
  const DateTimeDialog({
    super.key,
    required this.initialDraft,
    required this.onStartDateChanged,
    required this.onStartTimeChanged,
    required this.onEndDateChanged,
    required this.onEndTimeChanged,
    required this.onToggleEndTime,
  });

  final MurmrEvent initialDraft;
  final ValueChanged<DateTime> onStartDateChanged;
  final ValueChanged<shadcn.TimeOfDay> onStartTimeChanged;
  final ValueChanged<DateTime> onEndDateChanged;
  final ValueChanged<shadcn.TimeOfDay> onEndTimeChanged;
  final VoidCallback onToggleEndTime;

  @override
  Widget build(BuildContext context) {
    final startDate = useState(initialDraft.startDate);
    final startTime = useState(initialDraft.startTime);
    final endDate = useState(initialDraft.endDate);
    final endTime = useState(initialDraft.endTime);
    final hasEndTime = useState(initialDraft.hasEndTime);
    final showEndError = useState(false);

    return shadcn.AlertDialog(
      title: const shadcn.Text('Date & Time'),
      content: shadcn.ShadcnUI(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateTimeRow(
                label: 'Start',
                datePicker: CompactDatePicker(
                  value: startDate.value,
                  mode: shadcn.PromptMode.dialog,
                  stateBuilder: (date) =>
                      date.isBefore(
                        DateTime.now().subtract(const Duration(days: 1)),
                      )
                      ? shadcn.DateState.disabled
                      : shadcn.DateState.enabled,
                  onChanged: (v) {
                    if (v != null) startDate.value = v;
                  },
                  placeholder: const Text('Date'),
                ),
                timePicker: CompactTimePicker(
                  value: startTime.value,
                  mode: shadcn.PromptMode.dialog,
                  onChanged: (v) {
                    if (v != null) startTime.value = v;
                  },
                  placeholder: const Text('Time'),
                ),
              ),

              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                child: hasEndTime.value
                    ? EndDateTimeRow(
                        startDate: startDate,
                        startTime: startTime,
                        endDate: endDate,
                        endTime: endTime,
                        showError: showEndError,
                      )
                    : const SizedBox.shrink(),
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      hasEndTime.value ? 'Remove end time' : 'Add end time',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  shadcn.Switch(
                    value: hasEndTime.value,
                    onChanged: (_) {
                      hasEndTime.value = !hasEndTime.value;
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        shadcn.Button(
          style: const shadcn.ButtonStyle(
            variance: shadcn.ButtonVariance.primary,
            size: shadcn.ButtonSize.normal,
          ),
          onPressed: () {
            // Validate end datetime is after start datetime.
            if (hasEndTime.value) {
              final start = _toDateTime(startDate.value, startTime.value);
              final end = _toDateTime(endDate.value, endTime.value);
              if (start != null && end != null && !end.isAfter(start)) {
                showEndError.value = true;
                return;
              }
            }
            showEndError.value = false;
            if (startDate.value != null) onStartDateChanged(startDate.value!);
            if (startTime.value != null) onStartTimeChanged(startTime.value!);
            if (endDate.value != null) onEndDateChanged(endDate.value!);
            if (endTime.value != null) onEndTimeChanged(endTime.value!);
            // Call toggle once only if the flag actually changed.
            if (hasEndTime.value != initialDraft.hasEndTime) onToggleEndTime();
            Navigator.of(context).pop();
          },
          child: const Text('Done'),
        ),
      ],
    );
  }
}

/// Combines [date] and [time] into a single [DateTime], or null if either is
/// missing.
DateTime? _toDateTime(DateTime? date, shadcn.TimeOfDay? time) {
  if (date == null || time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
