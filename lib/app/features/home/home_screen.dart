// Need material here because shadcn port doesn't support floating buttons.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:murmr_mobile_app/providers/event_provider.dart';
import 'package:murmr_mobile_app/ui/components/event_card.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../utils/datetime_formatter.dart';
import '../../../utils/murmr_event.dart';
import '../../../utils/time_view.dart';
import '../../../providers/home_providers.dart';

// ── Flat-list item types ──────────────────────────────────────────────────────

/// Base type for items in the home feed flat list.
sealed class _HomeItem {}

/// A section divider shown above a group of events sharing the same time bucket.
final class _SectionHeaderItem extends _HomeItem {
  _SectionHeaderItem(this.label, this.bucketDate);

  /// Human-readable label, e.g. "Today", "This Week", "April".
  final String label;

  /// The canonical date representing this bucket (day midnight / ISO Monday /
  /// first of month). Used as the key into [sectionKeys].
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

// ── Grouping helpers ──────────────────────────────────────────────────────────

/// Returns the time bucket DateTime for [date] under [timeView].
///
/// - [TimeView.day]: midnight on the same calendar day.
/// - [TimeView.week]: midnight on the Monday of [date]'s ISO week.
/// - [TimeView.month]: the first day of [date]'s month.
/// - null [date]: returns a far-future sentinel so null-date events sort last.
DateTime _getBucket(DateTime? date, TimeView timeView) {
  if (date == null) return DateTime(9999);
  switch (timeView) {
    case TimeView.day:
      return DateTime(date.year, date.month, date.day);
    case TimeView.week:
      return DateFormatter.mondayOf(date);
    case TimeView.month:
      return DateTime(date.year, date.month);
  }
}

/// Builds a flat list of [_HomeItem]s — section headers interleaved with event
/// cards — sorted chronologically and grouped by [timeView] bucket.
///
/// [events] — raw provider output tuples (event, roomId, canEdit, hasAccepted).
/// [timeView] — determines the grouping granularity.
/// [sectionKeys] — a stable [Map] (owned by the widget via [useMemoized]) that
///   maps each bucket date to a [GlobalKey] for scroll-to navigation. New
///   buckets are registered via [Map.putIfAbsent]; existing keys are reused so
///   [Scrollable.ensureVisible] can locate them across rebuilds.
List<_HomeItem> _buildFlatList(
  List<(MurmrEvent, String, bool, bool)> events,
  TimeView timeView,
  Map<DateTime, GlobalKey> sectionKeys,
) {
  // Sort chronologically; null startDate sorts to the end.
  final sorted = [...events]
    ..sort((a, b) {
      final aDate = a.$1.startDate;
      final bDate = b.$1.startDate;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return aDate.compareTo(bDate);
    });

  // Build an insertion-ordered map of bucket → events list.
  final groups = <DateTime, List<(MurmrEvent, String, bool, bool)>>{};
  final groupOrder = <DateTime>[];

  for (final item in sorted) {
    final bucket = _getBucket(item.$1.startDate, timeView);
    if (!groups.containsKey(bucket)) {
      groups[bucket] = [];
      groupOrder.add(bucket);
    }
    groups[bucket]!.add(item);
  }

  // Flatten into [_HomeItem] list, registering GlobalKeys along the way.
  final result = <_HomeItem>[];
  for (final bucket in groupOrder) {
    sectionKeys.putIfAbsent(bucket, () => GlobalKey());
    final label = bucket.year == 9999
        ? 'Date TBD'
        : DateFormatter.homeViewDate(bucket, timeView, false);
    result.add(_SectionHeaderItem(label, bucket));
    for (final item in groups[bucket]!) {
      result.add(_EventCardItem(item.$1, item.$2, item.$3, item.$4));
    }
  }

  return result;
}

// ── HomeScreen ────────────────────────────────────────────────────────────────

/// The main feed screen showing all upcoming murmr events grouped by time.
///
/// Events are displayed as a continuous scroll with section headers that
/// contextualise when each group of events occurs (e.g. "Today", "Next Week").
/// [selectedDate] tracks the topmost visible section and drives the AppBar
/// title. The ← → arrows jump between sections.
class HomeScreen extends HookConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(dayProvider);
    final selectedTimeView = ref.watch(timeViewProvider);
    final asyncEvents = ref.watch(murmrEventsProvider);

    // A stable map of bucket date → GlobalKey, reset whenever the time view
    // changes so stale keys from the previous granularity are discarded.
    final sectionKeys = useMemoized(() => <DateTime, GlobalKey>{}, [
      selectedTimeView,
    ]);

    final scrollController = useScrollController();

    // Tracks which timeView the initial "scroll to today" has been performed
    // for. Storing the TimeView (not just a bool) means switching day↔week↔month
    // triggers a fresh auto-scroll to the nearest section.
    final lastAutoScrolledView = useState<TimeView?>(null);

    // ── Scroll listener: keep selectedDate in sync with visible section ──────

    useEffect(() {
      void onScroll() {
        // Walk all registered section headers and find the bottom-most one
        // that has already scrolled past the top quarter of the viewport.
        // That is the "current" section the user is reading.
        final threshold = MediaQuery.of(context).size.height * 0.25;
        DateTime? current;

        for (final entry in sectionKeys.entries) {
          final ctx = entry.value.currentContext;
          if (ctx == null) continue;
          final box = ctx.findRenderObject() as RenderBox?;
          if (box == null) continue;
          final dy = box.localToGlobal(Offset.zero).dy;
          if (dy <= threshold) {
            if (current == null || entry.key.isAfter(current)) {
              current = entry.key;
            }
          }
        }

        if (current != null && current != selectedDate) {
          ref.read(dayProvider.notifier).setDate(current);
        }
      }

      scrollController.addListener(onScroll);
      return () => scrollController.removeListener(onScroll);
      // Re-register the listener whenever selectedDate changes so the closure
      // captures the latest value for the equality check above.
      // ignore: missing_return
    }, [scrollController, selectedDate, sectionKeys]);

    // ── Section scroll helpers ────────────────────────────────────────────────

    /// Animates the list to the section identified by [bucketDate].
    void scrollToSection(DateTime bucketDate) {
      final key = sectionKeys[bucketDate];
      if (key?.currentContext != null) {
        Scrollable.ensureVisible(
          key!.currentContext!,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.0,
        );
      }
    }

    /// Advances [selectedDate] by one day/week/month and scrolls to that
    /// section if any events fall in it.
    void scrollToNext() {
      final step = switch (selectedTimeView) {
        TimeView.day => const Duration(days: 1),
        TimeView.week => const Duration(days: 7),
        TimeView.month => const Duration(days: 29),
      };
      final newDate = selectedDate.add(step);
      ref.read(dayProvider.notifier).setDate(newDate);
      scrollToSection(_getBucket(newDate, selectedTimeView));
    }

    /// Moves [selectedDate] back by one day/week/month and scrolls to that
    /// section if any events fall in it.
    void scrollToPrevious() {
      final step = switch (selectedTimeView) {
        TimeView.day => const Duration(days: 1),
        TimeView.week => const Duration(days: 7),
        TimeView.month => const Duration(days: 29),
      };
      final newDate = selectedDate.subtract(step);
      ref.read(dayProvider.notifier).setDate(newDate);
      scrollToSection(_getBucket(newDate, selectedTimeView));
    }

    // ── Scaffold ──────────────────────────────────────────────────────────────

    return Scaffold(
      appBar: AppBar(
        /// Central button which can be selected to change time granularity.
        title: TextButton(
          onPressed: () => ref.read(timeViewProvider.notifier).cycle(),
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(TextStyle(color: Colors.black)),
            foregroundColor: WidgetStatePropertyAll(Colors.black),
          ),
          child: shadcn.Text(
            //selectedTimeView.toString().split('.').last, //DateFormatter.homeViewDate(selectedDate, selectedTimeView, false),
            DateFormatter.homeViewDate(selectedDate, selectedTimeView, false),
            selectionColor: Colors.black,
          ).h4.mono,
        ),

        /// Jump to previous section.
        leading: IconButton(
          icon: const Icon(Icons.arrow_left),
          onPressed: scrollToPrevious,
        ),

        /// Jump to next section.
        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_right),
            onPressed: scrollToNext,
          ),
        ],

        /// View-mode selector (map / list / timeline).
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
          );

          // On first data load for a given time view, scroll to the section
          // nearest to today so the user lands at the present, not the past.
          if (lastAutoScrolledView.value != selectedTimeView &&
              flatList.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final todayBucket = _getBucket(DateTime.now(), selectedTimeView);
              // Find the first section at-or-after today.
              final sorted = sectionKeys.keys.toList()..sort();
              DateTime? target;
              for (final b in sorted) {
                if (!b.isBefore(todayBucket)) {
                  target = b;
                  break;
                }
              }
              // Fall back to the last section if all events are in the past.
              target ??= sorted.isNotEmpty ? sorted.last : null;
              if (target != null) scrollToSection(target);
              lastAutoScrolledView.value = selectedTimeView;
            });
          }

          if (flatList.isEmpty) {
            return const Center(child: Text('No events yet'));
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
                _EventCardItem() => Padding(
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
/// [key] — a [GlobalKey] passed by [HomeScreen] for [Scrollable.ensureVisible].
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
