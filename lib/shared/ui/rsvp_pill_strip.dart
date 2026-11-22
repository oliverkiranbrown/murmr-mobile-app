import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';

/// RSVP status category for a participant in a [RsvpPillStrip].
///
/// Used to drive border colour and text weight without requiring explicit
/// label text:
/// - [organiser]: amber border, bold
/// - [going]: amber border, medium weight
/// - [invited]: gray border, muted text
/// - [declined]: red border, muted text
enum RsvpPillKind { organiser, going, invited, declined }

/// Horizontally-scrollable strip of [RsvpPill] chips showing event participants.
///
/// Pills are ordered organiser → going → invited → declined. Border colour
/// communicates status; no text labels are used.
///
/// When [canEdit] is false and [MurmrEvent.rsvpVisibility] is false, shows
/// only an accepted-count summary string rather than individual names.
///
/// [event] — event whose membership lists to display.
/// [canEdit] — `true` when the current user is the organiser.
/// [compact] — when `true`, uses smaller pill padding and font size (for use
///   in list cards). Defaults to `false` (full event-screen size).
class RsvpPillStrip extends StatelessWidget {
  /// Creates an [RsvpPillStrip].
  ///
  /// [event] — event data to read attendees from.
  /// [canEdit] — `true` when the current user is the organiser.
  /// [compact] — controls pill sizing; pass `true` for card contexts.
  const RsvpPillStrip({
    super.key,
    required this.event,
    required this.canEdit,
    this.compact = false,
  });

  final MurmrEvent event;
  final bool canEdit;

  /// When `true`, pills use smaller padding and font (card context).
  /// When `false`, pills use full size (event-screen context).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final showFull = canEdit || event.rsvpVisibility;

    final hasAnyone =
        event.organiserProfiles.isNotEmpty ||
        event.acceptedUsers.isNotEmpty ||
        event.invitedUsers.isNotEmpty ||
        event.declinedUsers.isNotEmpty;

    if (!hasAnyone) {
      return Text(
        'No one invited yet',
        style: TextStyle(
          color: const Color(0xFF797D86),
          fontSize: compact ? 13.0 : null,
        ),
      );
    }

    if (!showFull) {
      final count = event.acceptedUsers.length;
      return Text(
        count == 0
            ? 'No one accepted yet'
            : '$count ${count == 1 ? 'person' : 'people'} going',
        style: TextStyle(
          color: const Color(0xFF797D86),
          fontSize: compact ? 13.0 : null,
        ),
      );
    }

    final gap = compact ? 6.0 : 8.0;
    final pills = <Widget>[
      // for (final u in event.organiserProfiles)
      //   RsvpPill(profile: u, kind: RsvpPillKind.organiser, compact: compact),
      for (final u in event.acceptedUsers)
        RsvpPill(profile: u, kind: RsvpPillKind.going, compact: compact),
      for (final u in event.invitedUsers)
        RsvpPill(profile: u, kind: RsvpPillKind.invited, compact: compact),
      for (final u in event.declinedUsers)
        RsvpPill(profile: u, kind: RsvpPillKind.declined, compact: compact),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 0 : 4),
        child: Row(
          children: [
            for (int i = 0; i < pills.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              pills[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// A pill-shaped chip showing a single participant's display name.
///
/// Border colour and text weight communicate RSVP status without labels.
/// Prefixes the name with a 🌐 globe emoji for web-RSVP participants.
///
/// [profile] — the participant to display.
/// [kind] — determines border colour and text weight.
/// [compact] — when `true`, uses smaller padding and font size (card context).
class RsvpPill extends StatelessWidget {
  /// Creates an [RsvpPill].
  ///
  /// [profile] — the participant whose name is shown.
  /// [kind] — RSVP status category, drives visual style.
  /// [compact] — pass `true` for card contexts; defaults to full size.
  const RsvpPill({
    super.key,
    required this.profile,
    required this.kind,
    this.compact = false,
  });

  final MurmrProfile profile;
  final RsvpPillKind kind;

  /// Controls pill size: compact = card context, full = event-screen context.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isWeb = profile.primaryIdentity.source == MurmrIdentitySource.webRsvp;

    final Color borderColor;
    final Color textColor;
    final FontWeight textWeight;
    final double borderWidth;

    switch (kind) {
      case RsvpPillKind.organiser:
        borderColor = const Color(0xFFE48A1B);
        textColor = const Color(0xFF18191B);
        textWeight = FontWeight.w700;
        borderWidth = 1.5;
      case RsvpPillKind.going:
        borderColor = const Color(0xFFE48A1B);
        textColor = const Color(0xFF18191B);
        textWeight = FontWeight.w500;
        borderWidth = 1.0;
      case RsvpPillKind.invited:
        borderColor = const Color(0xFF797D86);
        textColor = const Color(0xFF797D86);
        textWeight = FontWeight.w500;
        borderWidth = 1.0;
      case RsvpPillKind.declined:
        borderColor = const Color(0xFFB04040);
        textColor = const Color(0xFF797D86);
        textWeight = FontWeight.w500;
        borderWidth = 1.0;
    }

    final hPad = compact ? 8.0 : 12.0;
    final vPad = compact ? 4.0 : 6.0;
    final fontSize = compact ? 12.0 : 13.0;
    final emojiFontSize = compact ? 10.0 : 11.0;
    final emojiGap = compact ? 3.0 : 4.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
      decoration: BoxDecoration(
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isWeb) ...[
            Text('🌐', style: TextStyle(fontSize: emojiFontSize)),
            SizedBox(width: emojiGap),
          ],
          Text(
            profile.displayName,
            style: TextStyle(
              color: textColor,
              fontSize: fontSize,
              fontWeight: textWeight,
            ),
          ),
        ],
      ),
    );
  }
}
