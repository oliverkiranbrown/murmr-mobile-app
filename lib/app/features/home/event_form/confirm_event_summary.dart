import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/confirm_event_details.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/ui/frosted_card.dart';
import 'package:murmr_mobile_app/shared/ui/name_pill.dart';

/// Frosted ticket-style summary of the event about to be created.
///
/// Shows the accent strip, title, description, the date/location/link
/// details and the invitee pills.
///
/// [event] — the draft event being confirmed.
class ConfirmEventSummary extends StatelessWidget {
  const ConfirmEventSummary({super.key, required this.event});

  final MurmrEvent event;

  @override
  Widget build(BuildContext context) {
    return FrostedCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Accent strip — gives the card a poster/ticket header feel
          Container(
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFFE48A1B), // sandy-clay-500
              borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
            ),
          ),

          // Title + description
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              children: [
                Text(
                  event.title.isEmpty ? 'Untitled Event' : event.title,
                  style: const TextStyle(
                    color: Color(0xFF18191B),
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.15,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (event.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    event.description,
                    style: TextStyle(
                      color: Color(0xFF18191B).withValues(alpha: 0.6),
                      fontSize: 14,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // Details section (date, location, link)
          ConfirmEventDetails(event: event),

          // Guests
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Guests',
                  style: TextStyle(
                    color: Color(0xFF18191B).withValues(alpha: 0.45),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                event.invitedUsers.isEmpty
                    ? Text(
                        'No one invited yet',
                        style: TextStyle(
                          color: Color(0xFF18191B).withValues(alpha: 0.4),
                          fontSize: 13,
                        ),
                      )
                    : Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final user in event.invitedUsers)
                            NamePill(name: user.displayName),
                        ],
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
