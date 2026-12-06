import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/empty_state_phrases.dart';
import 'package:murmr_mobile_app/app/features/home/event_card.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_items.dart';
import 'package:murmr_mobile_app/app/features/home/home_screen_widgets.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_list_provider.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:murmr_mobile_app/shared/ui/invitation_cycler.dart';

/// The list feed: section dividers between the days, one [MurmrEventCard] per
/// event, and pull-to-refresh.
///
/// Past periods are rendered at half opacity so they read as history without
/// disappearing.
class HomeFeedList extends ConsumerWidget {
  /// The flattened feed: headers and cards in display order.
  final List<HomeFeedItem> items;

  /// Keys per day, so a section header can be scrolled to.
  final Map<DateTime, GlobalKey> sectionKeys;

  /// Controller for the list, shared with the header's period navigation.
  final ScrollController scrollController;

  /// The period the feed is showing, forwarded to each card.
  final DateTime selectedDate;

  /// Whether [selectedDate] is in the past.
  final bool isPastPeriod;

  /// Creates a [HomeFeedList].
  ///
  /// [items] — the flattened feed.
  /// [sectionKeys] — per-day keys.
  /// [scrollController] — the list's scroll controller.
  /// [selectedDate] — the displayed period.
  /// [isPastPeriod] — whether that period is in the past.
  const HomeFeedList({
    super.key,
    required this.items,
    required this.sectionKeys,
    required this.scrollController,
    required this.selectedDate,
    required this.isPastPeriod,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(murmrEventsProvider),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        controller: scrollController,
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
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
  }
}

/// What the feed shows when the period has no events: a cycling invitation to
/// create one, still pull-to-refreshable.
class HomeFeedEmptyState extends ConsumerWidget {
  /// The period being displayed.
  final DateTime selectedDate;

  /// The granularity of that period (day, week or month).
  final TimeView selectedTimeView;

  /// Whether the period is in the past.
  final bool isPastPeriod;

  /// Creates a [HomeFeedEmptyState].
  ///
  /// [selectedDate] — the displayed period.
  /// [selectedTimeView] — the period granularity.
  /// [isPastPeriod] — whether the period is in the past.
  const HomeFeedEmptyState({
    super.key,
    required this.selectedDate,
    required this.selectedTimeView,
    required this.isPastPeriod,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(murmrEventsProvider),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: 300,
          child: InvitationCycler(
            key: ValueKey(selectedDate),
            phrases:
                invitationPhrases[(selectedTimeView, isPastPeriod)] ?? [],
            quotes: communityQuotes,
          ),
        ),
      ),
    );
  }
}

/// What the feed shows when the event list failed to load: a pull-to-refresh
/// prompt that retries the provider.
class HomeFeedErrorState extends ConsumerWidget {
  /// Creates a [HomeFeedErrorState].
  const HomeFeedErrorState({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(murmrEventsProvider),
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
                  style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
