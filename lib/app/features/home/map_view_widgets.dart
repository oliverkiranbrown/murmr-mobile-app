import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Brand-orange circular pin marker, larger when selected.
class PinDot extends StatelessWidget {
  const PinDot({super.key, required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE48A1B),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: isSelected ? 3.5 : 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
/// Banner shown when some events in the period have no location set.
class NoLocationBanner extends StatelessWidget {
  const NoLocationBanner({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count == 1
        ? '1 event without a location'
        : '$count events without locations';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF6E7).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFBDA9D)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            shadcn.LucideIcons.mapPinOff,
            size: 14,
            color: Color(0xFF797D86),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF49505A)),
          ),
        ],
      ),
    );
  }
}
/// Shown when there are no events with locations (or no events at all).
class EmptyMapState extends StatelessWidget {
  const EmptyMapState({super.key, required this.withoutLocationCount});

  final int withoutLocationCount;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            shadcn.LucideIcons.mapPinOff,
            size: 48,
            color: Color(0xFFBBBBBB),
          ),
          const SizedBox(height: 16),
          const Text(
            'No events with locations',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF797D86),
              fontWeight: FontWeight.w500,
            ),
          ),
          if (withoutLocationCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              withoutLocationCount == 1
                  ? '1 event has no location set'
                  : '$withoutLocationCount events have no location set',
              style: const TextStyle(fontSize: 13, color: Color(0xFF9E9E9E)),
            ),
          ],
        ],
      ),
    );
  }
}
