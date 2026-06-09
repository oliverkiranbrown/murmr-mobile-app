// Need material here because shadcn port doesn't support floating buttons.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:murmr_mobile_app/providers/event_provider.dart';
import 'package:murmr_mobile_app/ui/components/event_card.dart';
import 'package:murmr_mobile_app/ui/components/floating_empty_state.dart';
import 'package:murmr_mobile_app/ui/components/floating_quote.dart';
import 'package:murmr_mobile_app/utils/empty_state_phrases.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../utils/datetime_formatter.dart';
import '../../../utils/murmr_event.dart';
import '../../../utils/time_view.dart';
import '../../../providers/home_providers.dart';

// ── Flat-list item types ──────────────────────────────────────────────────────

/// Base type for items in the home feed flat list.
sealed class _HomeItem {}

/// A section divider shown above a group of events sharing the same calendar day.
final class _SectionHeaderItem extends _HomeItem {
  _SectionHeaderItem(this.label, this.bucketDate);

  /// Human-readable label, e.g. "Today", "Mon 9 Jun".
  final String label;

  /// Midnight on the calendar day this section represents.
  final DateTime bucketDate;
}

/// A single event card row in the feed.
final class _EventCardItem extends _HomeItem {
  _EventCardItem(this.event, this.roomId, this.canEdit, this.hasAccepted);

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;
  final bool hasAccepted;
}

// ── Period filter helpers ─────────────────────────────────────────────────────

/// Returns true if [event]'s startDate falls within the period defined by
/// [selected] and [view].
///
/// Events with a null startDate are excluded from all filtered views.
///
/// [event] — the event to test.
/// [selected] — the currently selected date driving the period.
/// [view] — granularity (day / week / month).
bool _isInPeriod(MurmrEvent event, DateTime selected, TimeView view) {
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
bool _isPastPeriod(DateTime selected, TimeView view) {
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

// ── Grouping helper ───────────────────────────────────────────────────────────

/// Builds a flat list of [_HomeItem]s filtered to the selected period and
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
List<_HomeItem> _buildFlatList(
  List<(MurmrEvent, String, bool, bool)> events,
  TimeView timeView,
  Map<DateTime, GlobalKey> sectionKeys,
  DateTime selectedDate,
) {
  // Filter to the selected period; drop null-date (TBD) events.
  final filtered =
      events.where((e) => _isInPeriod(e.$1, selectedDate, timeView)).toList()
        ..sort((a, b) => a.$1.startDate!.compareTo(b.$1.startDate!));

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

  // Flatten into [_HomeItem] list, registering GlobalKeys for section identity.
  final result = <_HomeItem>[];
  for (final bucket in groupOrder) {
    sectionKeys.putIfAbsent(bucket, () => GlobalKey());
    // Day-level label: "Today", "Tomorrow", "Monday 9th Jun", etc.
    final label = DateFormatter.homeViewDate(bucket, TimeView.day, true);
    result.add(_SectionHeaderItem(label, bucket));
    for (final item in groups[bucket]!) {
      result.add(_EventCardItem(item.$1, item.$2, item.$3, item.$4));
    }
  }
  return result;
}

// ── HomeScreen ────────────────────────────────────────────────────────────────

/// The main feed screen showing murmr events for the selected time period.
///
/// The ← → arrows move the selected period forward/backward by one
/// day/week/month. The list is filtered to show only events within that period.
/// Past periods are navigable and shown with grayed-out (0.5 opacity) cards.
class HomeScreen extends HookConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(dayProvider);
    final selectedTimeView = ref.watch(timeViewProvider);
    final asyncEvents = ref.watch(murmrEventsProvider);

    // Stable GlobalKey map reset when the time view changes.
    final sectionKeys = useMemoized(() => <DateTime, GlobalKey>{}, [
      selectedTimeView,
    ]);

    final scrollController = useScrollController();

    // ── Navigation ────────────────────────────────────────────────────────────

    /// Advances [selectedDate] by one period and scrolls the list back to top.
    void scrollToNext() {
      final newDate = switch (selectedTimeView) {
        TimeView.day => selectedDate.add(const Duration(days: 1)),
        TimeView.week => selectedDate.add(const Duration(days: 7)),
        // Dart handles month overflow automatically (month 13 → January next year).
        TimeView.month => DateTime(selectedDate.year, selectedDate.month + 1),
      };
      ref.read(dayProvider.notifier).setDate(newDate);
      if (scrollController.hasClients) scrollController.jumpTo(0);
    }

    /// Retreats [selectedDate] by one period and scrolls the list back to top.
    void scrollToPrevious() {
      final newDate = switch (selectedTimeView) {
        TimeView.day => selectedDate.subtract(const Duration(days: 1)),
        TimeView.week => selectedDate.subtract(const Duration(days: 7)),
        // month 0 → December previous year.
        TimeView.month => DateTime(selectedDate.year, selectedDate.month - 1),
      };
      ref.read(dayProvider.notifier).setDate(newDate);
      if (scrollController.hasClients) scrollController.jumpTo(0);
    }

    // ── Scaffold ──────────────────────────────────────────────────────────────

    return Scaffold(
      appBar: AppBar(
        title: TextButton(
          onPressed: () => ref.read(timeViewProvider.notifier).cycle(),
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(TextStyle(color: Colors.black)),
            foregroundColor: WidgetStatePropertyAll(Colors.black),
          ),
          child: shadcn.Text(
            DateFormatter.homeViewDate(selectedDate, selectedTimeView, false),
            selectionColor: Colors.black,
          ).h4.mono,
        ),

        leading: IconButton(
          icon: const Icon(Icons.arrow_left),
          onPressed: scrollToPrevious,
        ),

        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_right),
            onPressed: scrollToNext,
          ),
        ],

        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  IconButton(
                    onPressed: () =>
                        ref.read(eventViewProvider.notifier).setMap(),
                    icon: Icon(shadcn.BootstrapIcons.map),
                  ),
                  IconButton(
                    onPressed: () =>
                        ref.read(eventViewProvider.notifier).setList(),
                    icon: Icon(shadcn.BootstrapIcons.list),
                  ),
                  IconButton(
                    onPressed: () =>
                        ref.read(eventViewProvider.notifier).setTimeline(),
                    icon: Icon(shadcn.BootstrapIcons.clockHistory),
                  ),
                ],
              ),
              const Divider(),
            ],
          ),
        ),
      ),

      // ── Body ────────────────────────────────────────────────────────────────
      body: asyncEvents.when(
        data: (events) {
          final flatList = _buildFlatList(
            events,
            selectedTimeView,
            sectionKeys,
            selectedDate,
          );

          final isPastPeriod = _isPastPeriod(selectedDate, selectedTimeView);

          if (flatList.isEmpty) {
            final phrases =
                emptyStatePhrases[(selectedTimeView, isPastPeriod)] ?? [];
            return _EmptyStateDecider(
              key: ValueKey(selectedDate),
              phrases: phrases,
            );
          }

          return ListView.builder(
            controller: scrollController,
            itemCount: flatList.length,
            itemBuilder: (context, index) {
              final item = flatList[index];
              return switch (item) {
                _SectionHeaderItem() => _SectionDivider(
                  key: sectionKeys[item.bucketDate],
                  label: item.label,
                ),
                _EventCardItem() => Opacity(
                  opacity: isPastPeriod ? 0.5 : 1.0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => context.push(
                        '/event',
                        extra: (
                          roomId: item.roomId,
                          event: item.event,
                          canEdit: item.canEdit,
                          hasAccepted: item.hasAccepted,
                        ),
                      ),
                      child: MurmrEventCard(
                        event: item.event,
                        canEdit: item.canEdit,
                        hasAccepted: item.hasAccepted,
                        selectedDate: selectedDate,
                        onAccept: () => ref
                            .read(murmrEventActionsProvider)
                            .acceptEvent(item.roomId),
                        onDecline: () => ref
                            .read(murmrEventActionsProvider)
                            .declineEvent(item.roomId),
                      ),
                    ),
                  ),
                ),
              };
            },
          );
        },
        error: (e, st) => Center(child: Text('Error: $e')),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),

      floatingActionButton: shadcn.IconButton.primary(
        icon: const Icon(Icons.add),
        shape: shadcn.ButtonShape.circle,
        size: shadcn.ButtonSize.large,
        density: shadcn.ButtonDensity.iconDense,
        onPressed: () {
          shadcn.openDrawer(
            context: context,
            builder: (context) => const EventCreationDrawer(),
            position: shadcn.OverlayPosition.bottom,
          );
        },
      ),
    );
  }
}

// ── Section divider widget ────────────────────────────────────────────────────

/// A subtle horizontal rule with a centred label used to separate event groups.
///
/// Styled as:  ───── TODAY ─────
///
/// [label] — the text to display between the two divider lines.
/// [key] — a [GlobalKey] passed by [HomeScreen] for stable ListView identity.
class _SectionDivider extends StatelessWidget {
  const _SectionDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
                color: Colors.grey[500],
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

// ── Empty state decider ───────────────────────────────────────────────────────

/// Randomly shows either a [FloatingEmptyState] (soft suggestion phrases) or a
/// [FloatingQuote] with ~50 % probability each.
///
/// The coin flip happens once in [initState], so the choice is stable for the
/// lifetime of the widget. Because the parent passes `key: ValueKey(selectedDate)`,
/// this widget is torn down and rebuilt on every navigation press, giving a fresh
/// random draw each time.
///
/// [phrases] — candidate strings forwarded to [FloatingEmptyState].
class _EmptyStateDecider extends StatefulWidget {
  const _EmptyStateDecider({super.key, required this.phrases});

  final List<String> phrases;

  @override
  State<_EmptyStateDecider> createState() => _EmptyStateDeciderState();
}

class _EmptyStateDeciderState extends State<_EmptyStateDecider> {
  late final bool _showQuote;
  late final Quote _quote;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _showQuote = rng.nextBool();
    _quote = communityQuotes[rng.nextInt(communityQuotes.length)];
  }

  @override
  Widget build(BuildContext context) {
    if (_showQuote) return FloatingQuote(quote: _quote);
    return FloatingEmptyState(phrases: widget.phrases);
  }
}
