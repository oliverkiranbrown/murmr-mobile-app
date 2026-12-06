// Need material here because shadcn port doesn't support floating buttons.
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_filter_banner.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_app_bar.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_body.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_error_state.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_items.dart';
import 'package:murmr_mobile_app/app/features/home/home_screen_widgets.dart';
import 'package:murmr_mobile_app/app/features/home/map_view.dart';
import 'package:murmr_mobile_app/app/features/home/timeline_view.dart';
import 'package:murmr_mobile_app/shared/providers/event_filter_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_list_provider.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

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
    final isPastPeriod = isPeriodInThePast(selectedDate, selectedTimeView);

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
      appBar: HomeFeedAppBar(
        selectedDate: selectedDate,
        selectedTimeView: selectedTimeView,
        isPastPeriod: isPastPeriod,
        onPrevious: scrollToPrevious,
        onNext: scrollToNext,
      ),

      // ── Body ────────────────────────────────────────────────────────────────────────────
      body: Column(
        children: [
          // Filter banner — shown when navigating from contacts/groups.
          const EventFilterBanner(),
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
                          final flatList = buildHomeFeed(
                            filteredEvents,
                            selectedTimeView,
                            sectionKeys,
                            selectedDate,
                          );

                          if (flatList.isEmpty) {
                            return HomeFeedEmptyState(
                              selectedDate: selectedDate,
                              selectedTimeView: selectedTimeView,
                              isPastPeriod: isPastPeriod,
                            );
                          }

                          return HomeFeedList(
                            items: flatList,
                            sectionKeys: sectionKeys,
                            scrollController: scrollController,
                            selectedDate: selectedDate,
                            isPastPeriod: isPastPeriod,
                          );
                        },
                        error: (e, st) => const HomeFeedErrorState(),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                      ),
                      if (isPastPeriod)
                        IgnorePointer(
                          child: CustomPaint(painter: StripePainter()),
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
