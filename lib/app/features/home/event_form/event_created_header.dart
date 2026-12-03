import 'package:flutter/material.dart';

/// Celebratory headline shown at the top of the event-created screen.
///
/// Renders a check icon, the text "Event Created!" in heavy weight, and the
/// [eventTitle] beneath it so the organiser can confirm the right event was
/// created. It deliberately replaces the old "back" affordance: by the time
/// this screen appears the draft has already been reset, so returning to a
/// previous step would reveal an emptied form (see issue #71).
class EventCreatedHeader extends StatelessWidget {
  /// Creates an [EventCreatedHeader].
  ///
  /// [eventTitle] — the title of the newly created event. Shown under the
  ///   headline, and omitted entirely when it is empty.
  const EventCreatedHeader({super.key, required this.eventTitle});

  /// The title of the event that was just created.
  final String eventTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 52),
        const SizedBox(height: 12),
        const Text(
          'Event Created!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF18191B),
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.1,
          ),
        ),
        if (eventTitle.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            eventTitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: const Color(0xFF18191B).withValues(alpha: 0.6),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
