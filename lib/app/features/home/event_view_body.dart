import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/event_public_link_toggle.dart';
import 'package:murmr_mobile_app/app/features/home/event_screen_header.dart';
import 'package:murmr_mobile_app/app/features/home/event_when_where_blocks.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/ui/rsvp_pill_strip.dart';

/// Read-only event details rendered over the blurred background.
///
/// [event] — current event data.
/// [canEdit] — `true` when the current user is the organiser; organisers
///   always see the full RSVP breakdown regardless of [MurmrEvent.rsvpVisibility].
/// [roomId] — Matrix room ID, used to persist the calendar-saved state via
///   [CalendarStore] so the button shows "View in calendar" on future opens.
class ViewBody extends StatefulWidget {
  const ViewBody({
    super.key,
    required this.event,
    required this.canEdit,
    required this.roomId,
  });

  final MurmrEvent event;
  final bool canEdit;
  final String roomId;

  @override
  State<ViewBody> createState() => ViewBodyState();
}

class ViewBodyState extends State<ViewBody> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title ─────────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Text(
                widget.event.title.isEmpty
                    ? 'Untitled Event'
                    : widget.event.title,
                style: const TextStyle(
                  fontFamily: 'serif',
                  color: Color(0xFF18191B),
                  fontSize: 88,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  letterSpacing: -1.5,
                ),
                maxLines: 2,
              ),
            ),
          ),

          const SizedBox(height: 16),
          const Divider(color: Color(0xFFFBDA9D), thickness: 1),
          const SizedBox(height: 16),

          // ── When ──────────────────────────────────────────────────
          EventWhenBlock(
            event: widget.event,
            roomId: widget.roomId,
          ),

          // ── Where: name + map tile ─────────
          EventWhereBlock(event: widget.event),

          if (widget.event.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Center(
              child: Text(
                widget.event.description,
                style: const TextStyle(
                  color: Color(0xFF49505A),
                  fontSize: 15,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],

          // ── Who ───────────────────────────────────────────────────
          const SizedBox(height: 16),
          const SectionHeading("Who's Coming?"),
          const SizedBox(height: 16),
          RsvpPillStrip(event: widget.event, canEdit: widget.canEdit),

          if (widget.canEdit) ...[
            const SizedBox(height: 24),
            PublicLinkToggle(roomId: widget.roomId, event: widget.event),
          ],
        ],
      ),
    );
  }
}
