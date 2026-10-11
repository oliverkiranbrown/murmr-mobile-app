// Need material here because shadcn port doesn't support floating buttons.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:murmr_mobile_app/app/features/home/map_view.dart';
import 'package:murmr_mobile_app/app/features/home/timeline_view.dart';
import 'package:murmr_mobile_app/providers/event_provider.dart';
import 'package:murmr_mobile_app/ui/components/event_card.dart';
import 'package:murmr_mobile_app/ui/components/invitation_cycler.dart';
import 'package:murmr_mobile_app/utils/empty_state_phrases.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../utils/datetime_formatter.dart';
import '../../../utils/murmr_event.dart';
import '../../../utils/time_view.dart';
import '../../../providers/home_providers.dart';

// ── Flat-list item types ────────────────────────────────────────────────────────────────────────────────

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

// ── Period filter helpers ────────────────────────────────────────────────────────────────────────────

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

// ── Grouping helper ────────────────────────────────────────────────────────────────────────────────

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

// ── HomeScreen ─────────────────────────────────────────────────────────────────────────────────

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
    final selectedEventView = ref.watch(eventViewProvider);
    final asyncEvents = ref.watch(murmrEventsProvider);

    // Stable GlobalKey map reset when the time view changes.
    final sectionKeys = useMemoized(() => <DateTime, GlobalKey>{}, [
      selectedTimeView,
    ]);

    final scrollController = useScrollController();
    final isPastPeriod = _isPastPeriod(selectedDate, selectedTimeView);

    // ── Navigation ────────────────────────────────────────────────────────────────────────────────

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

    // ── Scaffold ────────────────────────────────────────────────────────────────────────────────

    return Scaffold(
      appBar: AppBar(
        iconTheme: isPastPeriod
            ? const IconThemeData(color: Color(0xFF9E9E9E))
            : null,
        title: GestureDetector(
          onDoubleTap: () {
            final now = DateTime.now();
            ref
                .read(dayProvider.notifier)
                .setDate(DateTime(now.year, now.month, now.day));
          },
          child: TextButton(
            onPressed: () => ref.read(timeViewProvider.notifier).cycle(),
            style: ButtonStyle(
              textStyle: WidgetStatePropertyAll(TextStyle(color: Colors.black)),
              foregroundColor: WidgetStatePropertyAll(
                isPastPeriod ? const Color(0xFF9E9E9E) : Colors.black,
              ),
            ),
            child: shadcn.Text(
              DateFormatter.homeViewDate(selectedDate, selectedTimeView, false),
              selectionColor: Colors.black,
            ).h4.mono,
          ),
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
              IconTheme(
                data: IconThemeData(
                  color: isPastPeriod ? const Color(0xFF9E9E9E) : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    IconButton(
                      onPressed: () =>
                          ref.read(eventViewProvider.notifier).setMap(),
                      icon: Icon(
                        shadcn.BootstrapIcons.map,
                        color: selectedEventView == EventView.map
                            ? const Color(0xFFE48A1B)
                            : null,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        ref.read(eventViewProvider.notifier).setList();
                        final now = DateTime.now();
                        ref
                            .read(dayProvider.notifier)
                            .setDate(DateTime(now.year, now.month, now.day));
                      },
                      icon: Icon(
                        shadcn.BootstrapIcons.list,
                        color: selectedEventView == EventView.list
                            ? const Color(0xFFE48A1B)
                            : null,
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          ref.read(eventViewProvider.notifier).setTimeline(),
                      icon: Icon(
                        shadcn.BootstrapIcons.clockHistory,
                        color: selectedEventView == EventView.timeline
                            ? const Color(0xFFE48A1B)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ),
        ),
      ),

      // ── Body ────────────────────────────────────────────────────────────────────────────
      body: Column(
        children: [
          // Filter banner — shown when navigating from contacts/groups.
          if (ref.watch(eventFilterProvider) != null)
            Container(
              color: const Color(0xFFFFF3E0),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.filter_list, size: 18),
                  const Expanded(
                    child: Text(
                      'Filtered by contact',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => ref.read(eventFilterProvider.notifier).clear(),
                    child: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),
          Expanded(
            child: selectedEventView == EventView.map
                ? const MapView()
                : selectedEventView == EventView.timeline
                ? const TimelineView()
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      asyncEvents.when(
                        data: (events) {
                          final userFilter = ref.watch(eventFilterProvider);
                          final filteredEvents = userFilter != null
                              ? events.where((e) {
                                  final inviteeIds = e.$1.invitedUsers
                                      .where((p) => p.matrixUserId != null)
                                      .map((p) => p.matrixUserId!)
                                      .toSet();
                                  final organisers = e.$1.organisers.toSet();
                                  return userFilter.any(
                                    (uid) =>
                                        inviteeIds.contains(uid) ||
                                        organisers.contains(uid),
                                  );
                                }).toList()
                              : events;
                          final flatList = _buildFlatList(
                            filteredEvents,
                            selectedTimeView,
                            sectionKeys,
                            selectedDate,
                          );

                          if (flatList.isEmpty) {
                            return RefreshIndicator(
                              onRefresh: () async =>
                                  ref.invalidate(murmrEventsProvider),
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: 300,
                                  child: InvitationCycler(
                                    key: ValueKey(selectedDate),
                                    phrases:
                                        invitationPhrases[(
                                          selectedTimeView,
                                          isPastPeriod,
                                        )] ??
                                        [],
                                    quotes: communityQuotes,
                                  ),
                                ),
                              ),
                            );
                          }

                          return RefreshIndicator(
                            onRefresh: () async =>
                                ref.invalidate(murmrEventsProvider),
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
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
                                          onAccept: () {
                                            HapticFeedback.mediumImpact();
                                            ref
                                                .read(murmrEventActionsProvider)
                                                .acceptEvent(item.roomId);
                                          },
                                          onDecline: () {
                                            HapticFeedback.lightImpact();
                                            ref
                                                .read(murmrEventActionsProvider)
                                                .declineEvent(item.roomId);
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                };
                              },
                            ),
                          );
                        },
                        error: (e, st) => RefreshIndicator(
                          onRefresh: () async =>
                              ref.invalidate(murmrEventsProvider),
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: 300,
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.cloud_off_outlined,
                                      size: 48,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Could not load events',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Pull down to try again',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[400],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                      ),
                      if (isPastPeriod)
                        IgnorePointer(
                          child: CustomPaint(painter: _StripePainter()),
                        ),
                    ],
                  ),
          ),
        ],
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

// ── Section divider widget ────────────────────────────────────────────────────────────────────────────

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

// ── Past-period stripe overlay ─────────────────────────────────────────────────────────────────────

/// Paints 45-degree diagonal grey stripes across the full canvas area.
///
/// Used as an [IgnorePointer] overlay in [HomeScreen] when the selected period
/// is in the past, giving a clear visual signal that the view is read-only history.
class _StripePainter extends CustomPainter {
  const _StripePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x20808080)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const gap = 48.0;
    // Draw lines from the top edge down-right to the bottom edge, covering the
    // full canvas by starting well to the left of x=0.
    for (double x = -size.height; x <= size.width; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StripePainter old) => false;
}
