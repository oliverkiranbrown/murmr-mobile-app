import 'package:flutter/material.dart';

/// Full-bleed background widget for event screens.
///
/// Renders a flat soft-peach-50 (#fef6e7) fill — the app's standard
/// warm background colour — behind event content.
class EventBackground extends StatelessWidget {
  /// Creates an [EventBackground].
  const EventBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(color: Color(0xFFFEF6E7));
  }
}
