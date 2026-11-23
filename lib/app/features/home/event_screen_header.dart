import 'package:flutter/material.dart';

/// Top bar: optional delete bin (creator, view mode only) • centred title • X close.
///
/// In edit mode the X exits edit mode (returning to view mode) rather than
/// closing the screen. In view mode the X pops the route.
/// The bin is hidden in edit mode — cancelling edits is done via the bottom
/// bar's "Cancel" button.
///
/// [isEditing] — hides the bin when `true`.
/// [canEdit] — whether the current user is the creator.
/// [hasAccepted] — used to pick the view-mode title text.
/// [onClose] — called when the X is tapped; behaviour differs by mode.
/// [onDelete] — fires after user confirms deletion; `null` hides the bin.
class EventScreenHeader extends StatelessWidget {
  const EventScreenHeader({super.key, 
    required this.isEditing,
    required this.canEdit,
    required this.hasAccepted,
    required this.onClose,
    this.onDelete,
  });

  final bool isEditing;
  final bool canEdit;
  final bool hasAccepted;
  final VoidCallback onClose;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    /// String flag to tell user what they can do
    final pageStatus = isEditing
        ? 'Editing Event'
        : canEdit
        ? 'Your Event'
        : hasAccepted
        ? 'Event Details'
        : "You're Invited";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          if (canEdit && !isEditing)
            IconButton(
              iconSize: 18,
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(),
              icon: const Icon(Icons.delete_outline, color: Color(0xFFB0B4BC)),
              onPressed: onDelete,
            )
          else
            const SizedBox(width: 30),

          Expanded(
            child: Center(
              child: Text(
                pageStatus,
                style: const TextStyle(
                  color: Color(0xFFB0B4BC),
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),

          IconButton(
            iconSize: 18,
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.close, color: Color(0xFFB0B4BC)),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// A small uppercase section heading rendered in muted white.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Color(0xFF797D86),
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
      ),
    );
  }
}
