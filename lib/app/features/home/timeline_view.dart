import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Placeholder for the timeline view on the home screen.
///
/// The timeline view (`EventView.timeline`) has no implementation yet, so
/// this just shows a "Not implemented yet" message until it is built.
class TimelineView extends StatelessWidget {
  const TimelineView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            shadcn.BootstrapIcons.clockHistory,
            size: 48,
            color: Color(0xFFBBBBBB),
          ),
          const SizedBox(height: 16),
          const Text(
            'Not implemented yet',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF797D86),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
