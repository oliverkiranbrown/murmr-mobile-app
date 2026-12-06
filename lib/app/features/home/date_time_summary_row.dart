import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/date_time_dialog.dart';
import 'package:murmr_mobile_app/app/features/home/summary_row.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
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

    return SummaryRow(
      icon: Icons.calendar_today,
      onTap: () => _openDialog(context, draft, notifier),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            draft.startDate == null ? 'Add date & time' : 'Start: $startText',
            style: TextStyle(
              fontSize: 14,
              color: draft.startDate == null
                  ? const Color(0xFF797D86)
                  : const Color(0xFF18191B),
            ),
          ),
          if (endText != null) ...[
            const SizedBox(height: 2),
            Text(
              'End: $endText',
              style: const TextStyle(fontSize: 14, color: Color(0xFF18191B)),
            ),
          ],
        ],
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
      builder: (_) => DateTimeDialog(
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
