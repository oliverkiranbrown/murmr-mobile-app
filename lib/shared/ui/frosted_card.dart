import 'package:flutter/material.dart';

/// A warm card used to group content on light (soft-peach) backgrounds.
///
/// Renders a rounded container with a soft-peach-100 fill and a
/// soft-peach-200 border, consistent with the app's warm palette.
///
/// [child] — the content to display inside the card.
/// [padding] — inner padding; defaults to 20 px on all sides.
/// [borderRadius] — corner radius; defaults to 14.
class FrostedCard extends StatelessWidget {
  /// Creates a [FrostedCard].
  const FrostedCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 14,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: const Color(0xFFFBDA9D)), // soft-peach-200
      ),
      padding: padding ?? const EdgeInsets.all(20),
      child: child,
    );
  }
}
