import 'package:flutter/material.dart';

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
