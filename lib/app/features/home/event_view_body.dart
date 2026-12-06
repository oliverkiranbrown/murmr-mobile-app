import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/event_calendar_button.dart';
import 'package:murmr_mobile_app/app/features/home/event_public_link_toggle.dart';
import 'package:murmr_mobile_app/app/features/home/event_screen_header.dart';
import 'package:murmr_mobile_app/shared/calendar_store.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/maps_launcher.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/ui/rsvp_pill_strip.dart';
import 'package:murmr_mobile_app/shared/ui/static_map_tile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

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
          if (widget.event.startTime != null) ...[
            // Row with mirrored left spacer keeps the time optically centred
            // even when the calendar icon is large.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(width: widget.event.startDate != null ? 56.0 : 0.0),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      DateFormatter.formatTimeRange(
                        widget.event.startTime,
                        widget.event.endTime,
                        widget.event.hasEndTime,
                      ),
                      style: const TextStyle(
                        fontFamily: 'serif',
                        color: Color(0xFF18191B),
                        fontSize: 72,
                        fontWeight: FontWeight.w400,
                        height: 1.0,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                ),
                if (widget.event.startDate != null) ...[
                  const SizedBox(width: 8),
                  EventCalendarButton(
                    roomId: widget.roomId,
                    event: widget.event,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (widget.event.startDate != null) ...[
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  DateFormatter.full(widget.event.startDate!),
                  style: const TextStyle(
                    color: Color(0xFF49505A),
                    fontSize: 32,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                    letterSpacing: -1,
                  ),
                  maxLines: 1,
                ).mono.muted,
              ),
            ),
          ],

          // ── Where: name + map tile ─────────
          if (widget.event.location != null) ...[
            const SizedBox(height: 32),
            GestureDetector(
              onTap: () => launchMapsForLocation(widget.event.location!),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 52),
                    child: SizedBox(
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          widget.event.location!.shortName,
                          style: const TextStyle(
                            fontFamily: 'serif',
                            color: Color(0xFF18191B),
                            fontSize: 48,
                            fontWeight: FontWeight.w500,
                            height: 1.0,
                            letterSpacing: -1,
                          ),
                          maxLines: 1,
                        ).muted,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    child: Icon(
                      shadcn.LucideIcons.mapPin,
                      size: 44,
                      color: const Color(0xFF797D86),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: StaticMapTile(
                lat: widget.event.location!.lat,
                lng: widget.event.location!.lng,
                height: 160,
              ),
            ),
          ],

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

  /// Saves the event directly to the user's primary native calendar.
  ///
  /// Requests permission if needed. On success, persists the event ID via
  /// [CalendarStore] and flips the button to "View in calendar".
}
