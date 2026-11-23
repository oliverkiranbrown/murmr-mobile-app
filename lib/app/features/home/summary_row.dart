import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';

/// The shared chrome for the event-form summary rows.
///
/// A frosted card containing a leading [icon], a flexible [child] label area,
/// and a trailing chevron, wrapped in a tap handler. The event form uses one of
/// these per optional field (date/time, location, link) so they look and behave
/// identically; only the label area and the tap action differ.
class SummaryRow extends StatelessWidget {
  /// Leading icon shown at the start of the row.
  final IconData icon;

  /// The label area — usually a [Text] or a small [Column] of lines.
  final Widget child;

  /// Called when the row is tapped, typically to open the field's dialog.
  final VoidCallback onTap;

  /// Creates a [SummaryRow].
  ///
  /// [icon] — leading icon.
  /// [child] — the label area.
  /// [onTap] — tap handler.
  const SummaryRow({
    super.key,
    required this.icon,
    required this.child,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: FrostedCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF797D86)),
            const SizedBox(width: 12),
            Expanded(child: child),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFF797D86)),
          ],
        ),
      ),
    );
  }
}
