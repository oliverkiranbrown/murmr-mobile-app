import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/compact_date_picker.dart';
import 'package:hudl_mobile_app/ui/components/compact_time_picker.dart';
import 'package:hudl_mobile_app/ui/components/date_time_row.dart';
import 'package:hudl_mobile_app/ui/components/frosted_card.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A compact, tappable frosted-glass row that summarises the event's start
/// (and optional end) date/time.
///
/// Reads [eventDraftProvider] for the current values and displays a
/// one-line summary (e.g. "Start: 7/4/2025 • 19:00"). Tapping opens a dialog
/// that contains the full date/time pickers and end-time toggle.
///
/// Writes changes back to [eventDraftProvider] via its notifier when the
/// user taps "Done" in the dialog.
class DateTimeSummaryRow extends ConsumerWidget {
  /// Creates a [DateTimeSummaryRow].
  const DateTimeSummaryRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);
    final notifier = ref.read(eventDraftProvider.notifier);

    final startText = formatDateTime(draft.startDate, draft.startTime);
    final endText = draft.hasEndTime
        ? formatDateTime(draft.endDate, draft.endTime)
        : null;

    return GestureDetector(
      onTap: () => _openDialog(context, draft, notifier),
      child: FrostedCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 18,
              color: Colors.white.withValues(alpha: 0.8),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.startDate == null
                        ? 'Add date & time'
                        : 'Start: $startText',
                    style: TextStyle(
                      fontSize: 14,
                      color: draft.startDate == null
                          ? Colors.white.withValues(alpha: 0.45)
                          : Colors.white,
                    ),
                  ),
                  if (endText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'End: $endText',
                      style: const TextStyle(fontSize: 14, color: Colors.white),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  void _openDialog(
    BuildContext context,
    MurmrEvent draft,
    EventDraftNotifier notifier,
  ) {
    shadcn.showDialog(
      context: context,
      builder: (_) => _DateTimeDialog(
        initialDraft: draft,
        onStartDateChanged: notifier.setStartDate,
        onStartTimeChanged: notifier.setStartTime,
        onEndDateChanged: notifier.setEndDate,
        onEndTimeChanged: notifier.setEndTime,
        onToggleEndTime: notifier.toggleEndTime,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialog
// ---------------------------------------------------------------------------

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
class _DateTimeDialog extends HookWidget {
  const _DateTimeDialog({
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
                  stateBuilder: (date) => date.isBefore(DateTime.now())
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
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          DateTimeRow(
                            label: 'End',
                            datePicker: CompactDatePicker(
                              value: endDate.value,
                              mode: shadcn.PromptMode.dialog,
                              stateBuilder: (date) =>
                                  date.isBefore(DateTime.now())
                                  ? shadcn.DateState.disabled
                                  : shadcn.DateState.enabled,
                              onChanged: (v) {
                                if (v != null) endDate.value = v;
                              },
                              placeholder: const Text('Date'),
                            ),
                            timePicker: CompactTimePicker(
                              value: endTime.value,
                              mode: shadcn.PromptMode.dialog,
                              onChanged: (v) {
                                if (v != null) endTime.value = v;
                              },
                              placeholder: const Text('Time'),
                            ),
                          ),
                        ],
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
