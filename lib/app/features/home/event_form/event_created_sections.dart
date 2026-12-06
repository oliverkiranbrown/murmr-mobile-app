import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/invitee_card.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';

/// Section listing invitees who already have a Matrix account.
///
/// These people have already received a Matrix room invite, so the section is
/// purely informational: it shows an "Invited on Murmr (N)" heading and a wrap
/// of name pills, or an empty-state line when there is nobody to show.
///
/// [invitees] — the subset of event invitees whose
///   [MurmrProfile.matrixUserId] is non-null.
class InvitedOnMurmrSection extends StatelessWidget {
  /// Creates an [InvitedOnMurmrSection].
  ///
  /// [invitees] — invitees who already have a Matrix account.
  const InvitedOnMurmrSection({super.key, required this.invitees});

  /// Invitees who already have a Matrix account.
  final List<MurmrProfile> invitees;

  @override
  Widget build(BuildContext context) {
    return FrostedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel('Invited on Murmr (${invitees.length})'),
          const SizedBox(height: 10),
          if (invitees.isEmpty)
            const _EmptyLine('No one yet')
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final profile in invitees)
                  _NamePill(name: profile.displayName),
              ],
            ),
        ],
      ),
    );
  }
}

/// Section listing invitees who do not yet have a Matrix account.
///
/// Each profile is rendered as an [InviteeCard] so the organiser can send an
/// out-of-app invite (share sheet / SMS) for the event link. Shows a
/// "Not on Murmr yet (N)" heading, or an empty-state line when everyone is
/// already on Murmr.
///
/// [invitees] — the subset of event invitees whose
///   [MurmrProfile.matrixUserId] is null.
/// [roomId] — Matrix room ID of the newly created event, forwarded to each
///   [InviteeCard] for link generation.
/// [eventTitle] — event title, forwarded to each [InviteeCard] so its invite
///   message names the event.
class NotOnMurmrYetSection extends StatelessWidget {
  /// Creates a [NotOnMurmrYetSection].
  ///
  /// [invitees] — invitees without a Matrix account.
  /// [roomId] — Matrix room ID of the newly created event.
  /// [eventTitle] — title of the newly created event.
  const NotOnMurmrYetSection({
    super.key,
    required this.invitees,
    required this.roomId,
    required this.eventTitle,
  });

  /// Invitees who do not have a Matrix account.
  final List<MurmrProfile> invitees;

  /// Matrix room ID of the newly created event.
  final String roomId;

  /// Title of the newly created event.
  final String eventTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: _SectionLabel('Not on Murmr yet (${invitees.length})'),
        ),
        if (invitees.isEmpty)
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: _EmptyLine("Everyone's been invited on Murmr 🎉"),
          )
        else
          for (final profile in invitees)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InviteeCard(
              profile: profile,
              roomId: roomId,
              eventTitle: eventTitle,
            ),
          ),
      ],
    );
  }
}

/// Uppercase, letter-spaced heading used to label a section.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: const Color(0xFF18191B).withValues(alpha: 0.5),
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
      ),
    );
  }
}

/// A pill-shaped chip showing a single invitee's display name.
class _NamePill extends StatelessWidget {
  const _NamePill({required this.name});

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

/// Muted one-line message shown when a section has nothing to display.
class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF18191B).withValues(alpha: 0.45),
        fontSize: 13,
      ),
    );
  }
}
