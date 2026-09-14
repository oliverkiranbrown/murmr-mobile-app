import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Polished "Coming soon" placeholder for the timeline view.
///
/// The timeline view is planned but not yet implemented. This stub gives
/// beta testers a clear signal that the feature is coming without exposing
/// a raw "Not implemented yet" message.
class TimelineView extends StatelessWidget {
  const TimelineView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                shadcn.BootstrapIcons.clockHistory,
                size: 40,
                color: Color(0xFFE48A1B),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Timeline coming soon',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF18191B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'A scrollable view of all your events\nacross time is on the way.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
