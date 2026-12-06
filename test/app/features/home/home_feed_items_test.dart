// MurmrEvent.startTime is shadcn's TimeOfDay, so hide material's and take the
// shadcn one; material is still needed for GlobalKey.
import 'package:flutter/material.dart' hide TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/home/home_feed_items.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

MurmrEvent _event({DateTime? start, int hour = 12, int minute = 0}) =>
    MurmrEvent(
      title: 'event',
      startDate: start,
      startTime: TimeOfDay(hour: hour, minute: minute),
    );

void main() {
  // 2026-06-10 is a Wednesday, so its week runs Mon 8 June – Sun 14 June.
  final selected = DateTime(2026, 6, 10);

  group('isInPeriod', () {
    test('day view matches the same calendar day only', () {
      expect(
        isInPeriod(_event(start: DateTime(2026, 6, 10)), selected, TimeView.day),
        isTrue,
      );
      expect(
        isInPeriod(_event(start: DateTime(2026, 6, 11)), selected, TimeView.day),
        isFalse,
      );
    });

    test('week view matches Monday through Sunday', () {
      expect(
        isInPeriod(
          _event(start: DateTime(2026, 6, 8)),
          selected,
          TimeView.week,
        ),
        isTrue,
      );
      expect(
        isInPeriod(
          _event(start: DateTime(2026, 6, 14)),
          selected,
          TimeView.week,
        ),
        isTrue,
      );
      expect(
        isInPeriod(
          _event(start: DateTime(2026, 6, 7)),
          selected,
          TimeView.week,
        ),
        isFalse,
      );
      expect(
        isInPeriod(
          _event(start: DateTime(2026, 6, 15)),
          selected,
          TimeView.week,
        ),
        isFalse,
      );
    });

    test('month view matches year and month', () {
      expect(
        isInPeriod(
          _event(start: DateTime(2026, 6, 1)),
          selected,
          TimeView.month,
        ),
        isTrue,
      );
      expect(
        isInPeriod(
          _event(start: DateTime(2025, 6, 1)),
          selected,
          TimeView.month,
        ),
        isFalse,
      );
      expect(
        isInPeriod(
          _event(start: DateTime(2026, 7, 1)),
          selected,
          TimeView.month,
        ),
        isFalse,
      );
    });

    test('events with no start date are excluded', () {
      expect(isInPeriod(_event(), selected, TimeView.month), isFalse);
    });
  });

  group('isPeriodInThePast', () {
    test('day view: today is not past, yesterday is', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      expect(isPeriodInThePast(today, TimeView.day), isFalse);
      expect(
        isPeriodInThePast(today.subtract(const Duration(days: 1)), TimeView.day),
        isTrue,
      );
    });

    test('month view compares year then month', () {
      final now = DateTime.now();

      expect(isPeriodInThePast(DateTime(now.year, now.month), TimeView.month),
          isFalse);
      expect(
        isPeriodInThePast(DateTime(now.year, now.month - 1), TimeView.month),
        isTrue,
      );
      expect(
        isPeriodInThePast(DateTime(now.year - 1, now.month), TimeView.month),
        isTrue,
      );
    });
  });

  group('buildHomeFeed', () {
    test('groups by calendar day and orders cards by time of day', () {
      final sectionKeys = <DateTime, GlobalKey>{};

      final feed = buildHomeFeed(
        [
          (_event(start: DateTime(2026, 6, 10), hour: 18), 'late', false, false),
          (_event(start: DateTime(2026, 6, 10), hour: 9), 'early', true, false),
          (_event(start: DateTime(2026, 6, 11), hour: 8), 'next-day', false, true),
        ],
        TimeView.week,
        sectionKeys,
        selected,
      );

      // Two day sections, three cards.
      expect(feed.length, 5);
      expect(feed.first, isA<SectionHeaderItem>());
      expect(
        feed.whereType<EventCardItem>().map((item) => item.roomId).toList(),
        ['early', 'late', 'next-day'],
      );
      expect(sectionKeys.length, 2);
    });

    test('keeps the header and card fields intact', () {
      final feed = buildHomeFeed(
        [(_event(start: DateTime(2026, 6, 10)), 'room', true, true)],
        TimeView.day,
        <DateTime, GlobalKey>{},
        selected,
      );

      final header = feed.first as SectionHeaderItem;
      expect(header.bucketDate, DateTime(2026, 6, 10));

      final card = feed.last as EventCardItem;
      expect(card.roomId, 'room');
      expect(card.canEdit, isTrue);
      expect(card.hasAccepted, isTrue);
    });

    test('drops events outside the period and events with no date', () {
      final feed = buildHomeFeed(
        [
          (_event(start: DateTime(2026, 7, 1)), 'out-of-period', false, false),
          (_event(), 'undated', false, false),
        ],
        TimeView.month,
        <DateTime, GlobalKey>{},
        selected,
      );

      expect(feed, isEmpty);
    });
  });
}
