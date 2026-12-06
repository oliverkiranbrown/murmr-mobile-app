import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A settings row: a label, a supporting line, and a switch on the right.
///
/// Used for the draft's RSVP-visibility and public-link options, which differ
/// only in their copy and the setter they call.
class EventToggleRow extends StatelessWidget {
  /// Bold label for the setting.
  final String title;

  /// One-line explanation shown under [title].
  final String description;

  /// Current switch position.
  final bool value;

  /// Called with the new position when the switch is toggled.
  final ValueChanged<bool> onChanged;

  /// Creates an [EventToggleRow].
  ///
  /// [title] — label for the setting.
  /// [description] — supporting line under the label.
  /// [value] — current switch position.
  /// [onChanged] — invoked with the new position.
  const EventToggleRow({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF797D86),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        shadcn.Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}
