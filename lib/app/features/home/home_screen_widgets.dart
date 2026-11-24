import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A subtle horizontal rule with a centred label used to separate event groups.
///
/// Styled as:  ───── TODAY ─────
///
/// [label] — the text to display between the two divider lines.
/// [key] — a [GlobalKey] passed by [HomeScreen] for stable ListView identity.
class SectionDivider extends StatelessWidget {
  const SectionDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
                color: Colors.grey[500],
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}
/// Paints 45-degree diagonal grey stripes across the full canvas area.
///
/// Used as an [IgnorePointer] overlay in [HomeScreen] when the selected period
/// is in the past, giving a clear visual signal that the view is read-only history.
class StripePainter extends CustomPainter {
  const StripePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x20808080)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const gap = 48.0;
    // Draw lines from the top edge down-right to the bottom edge, covering the
    // full canvas by starting well to the left of x=0.
    for (double x = -size.height; x <= size.width; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(StripePainter old) => false;
}

/// Segmented icon row that switches the home feed between the map, list and
/// timeline views, with a divider beneath it.
///
/// Watches [eventViewProvider] for the active view and highlights the matching
/// icon. Tapping the list icon also resets [dayProvider] to today, since the
/// list view is a "today-first" reading of the feed.
///
/// [isPastPeriod] — when true the icons are greyed out to signal that the
///   selected period is read-only history.
class EventViewSwitcher extends ConsumerWidget {
  /// Creates an [EventViewSwitcher].
  ///
  /// [isPastPeriod] — whether the currently selected period is in the past.
  const EventViewSwitcher({super.key, required this.isPastPeriod});

  /// Whether the currently selected period is in the past.
  final bool isPastPeriod;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedEventView = ref.watch(eventViewProvider);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconTheme(
          data: IconThemeData(
            color: isPastPeriod ? const Color(0xFF9E9E9E) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                onPressed: () => ref.read(eventViewProvider.notifier).setMap(),
                icon: Icon(
                  shadcn.BootstrapIcons.map,
                  color: selectedEventView == EventView.map
                      ? const Color(0xFFE48A1B)
                      : null,
                ),
              ),
              IconButton(
                onPressed: () {
                  ref.read(eventViewProvider.notifier).setList();
                  final now = DateTime.now();
                  ref
                      .read(dayProvider.notifier)
                      .setDate(DateTime(now.year, now.month, now.day));
                },
                icon: Icon(
                  shadcn.BootstrapIcons.list,
                  color: selectedEventView == EventView.list
                      ? const Color(0xFFE48A1B)
                      : null,
                ),
              ),
              IconButton(
                onPressed: () =>
                    ref.read(eventViewProvider.notifier).setTimeline(),
                icon: Icon(
                  shadcn.BootstrapIcons.clockHistory,
                  color: selectedEventView == EventView.timeline
                      ? const Color(0xFFE48A1B)
                      : null,
                ),
              ),
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }
}
