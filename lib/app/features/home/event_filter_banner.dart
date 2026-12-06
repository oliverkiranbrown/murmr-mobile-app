import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/providers/event_filter_provider.dart';

/// The strip shown above the feed when the home screen was opened from a
/// contact or group: says the list is filtered, and clears the filter on tap.
///
/// Renders nothing when no filter is active.
class EventFilterBanner extends ConsumerWidget {
  /// Creates an [EventFilterBanner].
  const EventFilterBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(eventFilterProvider) == null) {
      return const SizedBox.shrink();
    }
    return Container(
      color: const Color(0xFFFFF3E0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.filter_list, size: 18),
          const Expanded(
            child: Text('Filtered by contact', style: TextStyle(fontSize: 13)),
          ),
          GestureDetector(
            onTap: () => ref.read(eventFilterProvider.notifier).clear(),
            child: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }
}
