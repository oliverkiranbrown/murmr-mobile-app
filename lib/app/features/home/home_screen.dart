// Need material here because shadcn port doesn't support floating buttons.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/empty_state_phrases.dart';
import 'package:murmr_mobile_app/app/features/home/event_card.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_app_bar.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_items.dart';
import 'package:murmr_mobile_app/app/features/home/home_screen_widgets.dart';
import 'package:murmr_mobile_app/app/features/home/map_view.dart';
import 'package:murmr_mobile_app/app/features/home/timeline_view.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_filter_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_list_provider.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:murmr_mobile_app/shared/ui/invitation_cycler.dart';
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
                          final flatList = buildHomeFeed(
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
                                  SectionHeaderItem() => SectionDivider(
                                    key: sectionKeys[item.bucketDate],
                                    label: item.label,
                                  ),
                                  EventCardItem() => Opacity(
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
