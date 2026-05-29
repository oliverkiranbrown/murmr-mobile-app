import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:murmr_mobile_app/utils/datetime_formatter.dart';
import 'package:murmr_mobile_app/utils/murmr_event.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';

/// Card widget that displays a summary of a murmr event in the home feed.
///
/// Uses a flat cornsilk-50 background from the warmPeach palette, with a
/// sandy-clay-500 border when the current user has accepted the invite.
///
/// [event] — event data to display.
/// [canEdit] — `true` when the current user created the event.
/// [hasAccepted] — `true` when the current user has joined the room.
/// [onAccept] — called when the user taps Accept.
/// [onDecline] — called when the user taps Decline.
class MurmrEventCard extends StatelessWidget {
  /// Creates a [MurmrEventCard].
  ///
  /// [event] — event data to display.
  /// [canEdit] — `true` when the current user created the event.
  /// [hasAccepted] — `true` when the current user has joined the room.
  /// [selectedDate] — the date currently selected in the home feed; used to
  ///   compute the "Day X of N" badge for multi-day events. Pass `null` (or
  ///   omit) to suppress the badge.
  /// [onAccept] — called when the user taps Accept.
  /// [onDecline] — called when the user taps Decline.
  const MurmrEventCard({
    super.key,
    required this.event,
    required this.canEdit,
    required this.hasAccepted,
    this.selectedDate,
    this.onAccept,
    this.onDecline,
  });

  final MurmrEvent event;
  final bool canEdit;
  final bool hasAccepted;

  /// The date selected in the home feed, used for the multi-day progress badge.
  final DateTime? selectedDate;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final showAcceptDecline = !canEdit && !hasAccepted;
    final multiDayLabel = selectedDate != null
        ? _multiDayLabel(event, selectedDate!)
        : null;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasAccepted
              ? const Color(0xFFE48A1B) // sandy-clay-500
              : const Color(0xFFFBDA9D), // soft-peach-200
          width: hasAccepted ? 2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Center(
                    child: Text(
                      event.title.isEmpty ? 'Untitled Event' : event.title,
                      style: const TextStyle(
                        color: Color(0xFF18191B),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  // Description
                  if (event.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        event.description,
                        style: const TextStyle(
                          color: Color(0xFF49505A),
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],

                  // Multi-day progress badge
                  if (multiDayLabel != null) ...[
                    const SizedBox(height: 6),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7B53B), // soft-peach-400
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          multiDayLabel,
                          style: const TextStyle(
                            color: Color(0xFF18191B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],

                  const _Divider(),
                  const SizedBox(height: 12),

                  // Start time
                  _DetailRow(
                    icon: Icons.play_arrow,
                    label: 'Start',
                    value: formatDateTime(event.startDate, event.startTime),
                  ),

                  if (event.hasEndTime) ...[
                    const SizedBox(height: 8),
                    _DetailRow(
                      icon: Icons.stop,
                      label: 'End',
                      value: formatDateTime(event.endDate, event.endTime),
                    ),
                  ],

                  // Location
                  if (event.location != null) ...[
                    const _Divider(),
                    const SizedBox(height: 12),
                    _DetailRow(
                      icon: Icons.location_on,
                      label: 'Where',
                      value: event.location!.displayName
                          .split(',')
                          .first
                          .trim(),
                    ),
                  ],

                  // Link
                  if (event.linkUrl.isNotEmpty) ...[
                    const _Divider(),
                    const SizedBox(height: 12),
                    _LinkRow(
                      url: event.linkUrl,
                      label: event.linkLabel.isNotEmpty
                          ? event.linkLabel
                          : event.linkUrl,
                    ),
                  ],

                  // RSVP summary
                  const _Divider(),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.group,
                        size: 16,
                        color: Color(0xFF797D86),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _RsvpSummary(event: event, canEdit: canEdit),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Accept / Decline buttons
            if (showAcceptDecline) ...[
              const Divider(height: 1, color: Color(0xFFFBDA9D)),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onDecline,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: Text(
                            'Decline',
                            style: TextStyle(
                              color: Colors.red.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1, color: Color(0xFFFBDA9D)),
                  Expanded(
                    child: InkWell(
                      onTap: onAccept,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: Text(
                            'Accept',
                            style: TextStyle(
                              color: Color(0xFFE48A1B), // sandy-clay-500
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Returns "Day X of N" if [event] is multi-day and [selectedDate] falls
/// within its range, otherwise `null`.
///
/// [event] — the event to inspect.
/// [selectedDate] — the currently-selected date in the home feed.
///
/// Returns `null` when [event.endDate] is null, equals [event.startDate], or
/// when [selectedDate] is outside the event's date range.
String? _multiDayLabel(MurmrEvent event, DateTime selectedDate) {
  final start = event.startDate;
  final end = event.endDate;
  if (start == null || end == null) return null;
  final startDay = DateTime(start.year, start.month, start.day);
  final endDay = DateTime(end.year, end.month, end.day);
  if (!endDay.isAfter(startDay)) return null;
  final sel = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
  final x = sel.difference(startDay).inDays + 1;
  final n = endDay.difference(startDay).inDays + 1;
  // In week/month views the selected date may fall outside the event's range
  // (the event just overlaps the window). Hide the badge in that case rather
  // than showing a nonsensical "Day -1 of 3" or "Day 5 of 3".
  if (x < 1 || x > n) return null;
  return 'Day $x of $n';
}

// ---------------------------------------------------------------------------
// Small private widgets
// ---------------------------------------------------------------------------

/// A subtle warm divider between card sections.
class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(height: 1, color: Color(0xFFFBDA9D)), // soft-peach-200
    );
  }
}

/// A single icon + label + value row.
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF797D86)),
        const SizedBox(width: 6),
        Text(
          '$label:',
          style: const TextStyle(
            color: Color(0xFF18191B),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: Color(0xFF49505A), fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// A tappable link row showing a link icon, display label, and external link icon.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.url, required this.label});

  final String url;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        try {
          await FlutterWebAuth2.authenticate(
            url: url,
            callbackUrlScheme: 'murmr',
          );
        } on PlatformException catch (e) {
          if (e.code == 'CANCELED') return;
          rethrow;
        }
      },
      child: Row(
        children: [
          const Icon(Icons.link, size: 16, color: Color(0xFF797D86)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFE48A1B), // sandy-clay-500
                fontSize: 13,
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFFE48A1B),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.open_in_new, size: 13, color: Color(0xFF797D86)),
        ],
      ),
    );
  }
}

/// Compact RSVP attendee summary for the event card.
///
/// When the organiser ([canEdit]) or [MurmrEvent.rsvpVisibility] is `true`,
/// shows accepted, pending, and declined pills grouped by status. Otherwise
/// shows only a plain list of pending+accepted names.
class _RsvpSummary extends StatelessWidget {
  const _RsvpSummary({required this.event, required this.canEdit});

  final MurmrEvent event;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final showFull = canEdit || event.rsvpVisibility;
    final hasAnyone =
        event.acceptedUsers.isNotEmpty ||
        event.invitedUsers.isNotEmpty ||
        event.declinedUsers.isNotEmpty;

    if (!hasAnyone) {
      return const Text(
        'No one invited yet',
        style: TextStyle(color: Color(0xFF797D86), fontSize: 13),
      );
    }

    if (!showFull) {
      // Visibility off — show all names without status differentiation.
      final all = [...event.acceptedUsers, ...event.invitedUsers];
      return Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final user in all)
            _Pill(
              user.displayName,
              isWebRsvp:
                  user.primaryIdentity.source == MurmrIdentitySource.webRsvp,
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (event.acceptedUsers.isNotEmpty)
          _RsvpGroup(
            users: event.acceptedUsers,
            color: const Color(0xFFE48A1B), // sandy-clay-500
          ),
        if (event.invitedUsers.isNotEmpty) ...[
          if (event.acceptedUsers.isNotEmpty) const SizedBox(height: 4),
          _RsvpGroup(users: event.invitedUsers, color: const Color(0xFF797D86)),
        ],
        if (event.declinedUsers.isNotEmpty) ...[
          if (event.acceptedUsers.isNotEmpty || event.invitedUsers.isNotEmpty)
            const SizedBox(height: 4),
          _RsvpGroup(
            users: event.declinedUsers,
            color: const Color(0xFFB04040),
            strikethrough: true,
          ),
        ],
      ],
    );
  }
}

/// A row of [_Pill]s for one RSVP status group within [_RsvpSummary].
class _RsvpGroup extends StatelessWidget {
  const _RsvpGroup({
    required this.users,
    required this.color,
    this.strikethrough = false,
  });

  final List<MurmrProfile> users;
  final Color color;
  final bool strikethrough;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final user in users)
          _Pill(
            user.displayName,
            color: color,
            strikethrough: strikethrough,
            isWebRsvp:
                user.primaryIdentity.source == MurmrIdentitySource.webRsvp,
          ),
      ],
    );
  }
}

/// A small pill chip showing an invitee name.
///
/// [color] overrides the default text and border colour (used to differentiate
/// RSVP status groups). [strikethrough] adds a line through the name for
/// declined attendees. [isWebRsvp] prefixes the name with a 🌐 globe emoji
/// for participants who RSVPd via the public web link.
class _Pill extends StatelessWidget {
  const _Pill(
    this.name, {
    this.color,
    this.strikethrough = false,
    this.isWebRsvp = false,
  });

  final String name;
  final Color? color;
  final bool strikethrough;
  final bool isWebRsvp;

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? const Color(0xFF18191B);
    final borderColor = color ?? const Color(0xFFF7B53B); // soft-peach-400
    final displayName = isWebRsvp ? '🌐 $name' : name;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        displayName,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          decoration: strikethrough ? TextDecoration.lineThrough : null,
          decorationColor: textColor,
        ),
      ),
    );
  }
}
