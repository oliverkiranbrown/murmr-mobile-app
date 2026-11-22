import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/providers/event_filter_provider.dart';

void main() {
  group('EventFilterNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('initial state is null', () {
      final filter = container.read(eventFilterProvider);
      expect(filter, isNull);
    });

    test('filterByUsers sets the user ID set', () {
      final ids = {'@alice:murmr.coop', '@bob:murmr.coop'};
      container.read(eventFilterProvider.notifier).filterByUsers(ids);
      expect(container.read(eventFilterProvider), equals(ids));
    });

    test('clear resets to null', () {
      container.read(eventFilterProvider.notifier).filterByUsers(
        {'@alice:murmr.coop'},
      );
      container.read(eventFilterProvider.notifier).clear();
      expect(container.read(eventFilterProvider), isNull);
    });

    test('filterByUsers replaces previous filter', () {
      container.read(eventFilterProvider.notifier).filterByUsers(
        {'@alice:murmr.coop'},
      );
      final newIds = {'@bob:murmr.coop', '@charlie:murmr.coop'};
      container.read(eventFilterProvider.notifier).filterByUsers(newIds);
      expect(container.read(eventFilterProvider), equals(newIds));
    });

    test('filterByUsers with empty set is non-null', () {
      container.read(eventFilterProvider.notifier).filterByUsers({});
      expect(container.read(eventFilterProvider), isNotNull);
      expect(container.read(eventFilterProvider), isEmpty);
    });
  });
}
