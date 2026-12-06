import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_metrics.dart';

/// The translucent band marking which time the wheels are currently on.
///
/// Returns a [Positioned], so it must be used directly inside the picker's
/// [Stack].
class WheelSelectionBand extends StatelessWidget {
  /// Height of the picker viewport; the band is centred within it.
  final double height;

  /// Creates a [WheelSelectionBand].
  ///
  /// [height] — the picker viewport height in logical pixels.
  const WheelSelectionBand({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: (height - wheelItemExtent) / 2,
      left: 0,
      right: 0,
      height: wheelItemExtent,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 12),
      ),
    );
  }
}

/// The fade that hides the top or bottom of the drum-roll, so items appear to
/// curve away rather than being cut off.
///
/// Wrapped in [IgnorePointer] so the wheel underneath stays scrollable. Returns
/// a [Positioned], so it must be used directly inside the picker's [Stack].
class WheelFadeGradient extends StatelessWidget {
  /// Colour the gradient fades into, read from the dialog's surface.
  final Color surface;

  /// Whether the solid edge sits at the top rather than the bottom.
  final bool fromTop;

  /// Creates a [WheelFadeGradient].
  ///
  /// [surface] — the colour to blend into.
  /// [fromTop] — true for the top fade, false for the bottom one.
  const WheelFadeGradient({
    super.key,
    required this.surface,
    required this.fromTop,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: fromTop ? 0 : null,
      bottom: fromTop ? null : 0,
      left: 0,
      right: 0,
      height: wheelItemExtent * 2,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: fromTop ? Alignment.topCenter : Alignment.bottomCenter,
              end: fromTop ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [surface, surface.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
