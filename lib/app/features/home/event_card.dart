import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/ui/rsvp_pill_strip.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Card widget that displays a summary of a murmr event in the home feed.
///
/// Styled as a mini editorial poster — serif title, icon-only detail rows,
/// and a horizontally-scrollable RSVP pill strip — matching the visual
/// language of [EventScreen] at a compact scale.
///
/// [event] — event data to display.
/// [canEdit] — `true` when the current user created the event.
/// [hasAccepted] — `true` when the current user has joined the room.
/// [selectedDate] — the date currently selected in the home feed; used to
///   compute the "Day X of N" badge for multi-day events. Pass `null` to
///   suppress the badge.
/// [onAccept] — called when the user taps Accept.
/// [onDecline] — called when the user taps Decline.
class MurmrEventCard extends StatelessWidget {
  /// Creates a [MurmrEventCard].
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasAccepted
              ? const Color(0xFFE48A1B) // sandy-clay-500 — amber when accepted
              : const Color(0xFFFBDA9D), // soft-peach-200
          width: hasAccepted ? 2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title — serif to match EventScreen poster aesthetic
                  Text(
                    event.title.isEmpty ? 'Untitled Event' : event.title,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      color: Color(0xFF18191B),
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      letterSpacing: -0.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Description
                  if (event.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      event.description,
                      style: const TextStyle(
                        color: Color(0xFF49505A),
                        fontSize: 13,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // Multi-day progress badge
                  if (multiDayLabel != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7B53B),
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
                  ],

                  const SizedBox(height: 14),
                  const Divider(height: 1, color: Color(0xFFFBDA9D)),
                  const SizedBox(height: 14),

                  // Time row — icon only, no "Start:" label
                  Row(
                    children: [
                      const Icon(
                        shadcn.BootstrapIcons.calendar2,
                        size: 16,
                        color: Color(0xFF797D86),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _compactEventTime(event),
                          style: const TextStyle(
                            color: Color(0xFF18191B),
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // Location row — icon only, no "Where:" label
                  if (event.location != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          shadcn.LucideIcons.mapPin,
                          size: 16,
                          color: Color(0xFF797D86),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            event.location!.shortName,
                            style: const TextStyle(
                              color: Color(0xFF18191B),
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Link row
                  if (event.linkUrl.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _LinkRow(
                      url: event.linkUrl,
                      label: event.linkLabel.isNotEmpty
                          ? event.linkLabel
                          : event.linkUrl,
                    ),
                  ],

                  const SizedBox(height: 14),
                  const Divider(height: 1, color: Color(0xFFFBDA9D)),
                  const SizedBox(height: 10),

                  // RSVP pill strip
                  RsvpPillStrip(event: event, canEdit: canEdit, compact: true),

                  const SizedBox(height: 14),
                ],
              ),
            ),

            // Accept / Decline footer — only for pending invitees
            if (showAcceptDecline) ...[
              const Divider(height: 1, color: Color(0xFFFBDA9D)),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onDecline,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: Text(
                            'Decline',
                            style: TextStyle(
                              color: Color(0xFFB04040),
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
                              color: Color(0xFFE48A1B),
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
  // Hide badge when selected date falls outside the event's range.
  if (x < 1 || x > n) return null;
  return 'Day $x of $n';
}

/// Formats event start date and time into a compact single-line string.
///
/// Examples: "Fri 20 Jun · 7PM → 10PM", "Fri 20 Jun", "7PM → 10PM", "TBD".
///
/// [event] — the event whose time to format.
///
/// Returns a string combining the short date and time range, omitting
/// whichever parts are absent.
String _compactEventTime(MurmrEvent event) {
  const shortWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final date = event.startDate;
  final timeStr = DateFormatter.formatTimeRange(
    event.startTime,
    event.endTime,
    event.hasEndTime,
  );

  if (date == null) return timeStr;

  final weekday = shortWeekdays[date.weekday - 1];
  final month = shortMonths[date.month - 1];
  final dateStr = '$weekday ${date.day} $month';

  if (event.startTime == null) return dateStr;
  return '$dateStr · $timeStr';
}

// ---------------------------------------------------------------------------
// Private widgets
// ---------------------------------------------------------------------------

/// A tappable link row showing a link icon, display label, and external link icon.
///
/// [url] — the URL to open when tapped.
/// [label] — the display text; falls back to [url] when no label is set.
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
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFE48A1B),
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
