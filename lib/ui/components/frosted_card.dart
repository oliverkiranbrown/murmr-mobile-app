import 'dart:ui';

import 'package:flutter/material.dart';

/// A frosted-glass card used to group content over blurred dark backgrounds.
///
/// Renders a [BackdropFilter] blur behind a semi-transparent white container
/// with a subtle white border — matching the aesthetic of the event detail
/// screen. Use this wherever content needs to "float" over a blurred
/// pixel-art or gradient background.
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          padding: padding ?? const EdgeInsets.all(20),
          child: child,
        ),
      ),
    );
  }
}
