import 'package:flutter/material.dart';

/// A header row used across all event creation drawer steps.
///
/// Renders a close/back [leading] icon on the left, a centred [title], and an
/// optional [trailing] icon on the right.
///
/// Extracted from `input_details.dart` (issue #75) so the drawer steps can share
/// one header without padding that file past its file-length pin.
class EventDrawerHeader extends StatelessWidget {
  /// Creates an [EventDrawerHeader].
  ///
  /// [title] — the page title shown centred in the header.
  /// [leading] — the leading icon button (e.g. close or back).
  /// [trailing] — optional trailing icon button (e.g. forward arrow); when
  ///   `null` a blank placeholder keeps the title centred.
  const EventDrawerHeader({
    super.key,
    required this.title,
    required this.leading,
    this.trailing,
  });

  /// The page title shown centred in the header.
  final String title;

  /// The leading icon button (close, back, …).
  final Widget leading;

  /// Optional trailing icon button; a blank placeholder when null.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          leading,
          Expanded(
            child: Center(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF18191B),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          trailing ?? const SizedBox(width: 40), // keeps title centred
        ],
      ),
    );
  }
}
