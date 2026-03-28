import 'package:flutter/material.dart';

/// Warm gradient placeholder used as the background for event screens.
///
/// Renders a three-stop orange-to-purple gradient that is designed to be
/// blurred by a [BackdropFilter] sitting directly above it. Extracted as a
/// standalone widget so it can be reused across any screen that shows event
/// content (detail view, cover-photo picker, etc.) and swapped out for a real
/// event image in a future iteration.
///
/// Typical usage:
/// ```dart
/// Stack(
///   fit: StackFit.expand,
///   children: [
///     const EventPlaceholderBackground(),
///     BackdropFilter(
///       filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
///       child: Container(color: Colors.black.withValues(alpha: 0.45)),
///     ),
///     // … your content …
///   ],
/// )
/// ```
class EventPlaceholderBackground extends StatelessWidget {
  /// Creates an [EventPlaceholderBackground].
  const EventPlaceholderBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6B35), Color(0xFFFF8C42), Color(0xFF2D1B69)],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}
