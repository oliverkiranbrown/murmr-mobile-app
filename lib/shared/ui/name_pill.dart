import 'package:flutter/material.dart';

/// A pill-shaped chip showing a single display name.
///
/// The confirm-event summary and the event-created invitee sections both grew
/// their own private copy of this chip, down to the same box constraints and
/// peach border.
///
/// [name] — the display name to show; truncated with an ellipsis past 180px.
class NamePill extends StatelessWidget {
  const NamePill({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF7B53B)), // soft-peach-400
      ),
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xFF18191B), fontSize: 13),
      ),
    );
  }
}
