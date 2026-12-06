import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/event_card_helpers.dart';
import 'package:murmr_mobile_app/app/features/home/event_card_widgets.dart';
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
    final dayLabel = selectedDate == null
        ? null
        : multiDayLabel(event, selectedDate!);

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
                  if (dayLabel != null) ...[
                    const SizedBox(height: 8),
                    EventCardMultiDayBadge(label: dayLabel),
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
                          compactEventTime(event),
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
                    EventCardLinkRow(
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
            if (showAcceptDecline)
              EventCardAcceptDecline(onAccept: onAccept, onDecline: onDecline),
          ],
        ),
      ),
    );
  }
}
