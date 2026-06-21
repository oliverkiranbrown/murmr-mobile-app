import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Creates a fresh [ProviderContainer] for a single test, applying
/// [overrides] (typically swapping `matrixServiceProvider`/`matrixSyncProvider`
/// for fakes) and registering disposal via [addTearDown].
///
/// Use this in every provider test instead of constructing
/// [ProviderContainer] directly, so containers are never accidentally shared
/// or left undisposed between tests.
ProviderContainer createContainer({List<Override> overrides = const []}) {
  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);
  return container;
}
