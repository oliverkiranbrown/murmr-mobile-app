import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/app/features/home/event_calendar_button.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/maps_launcher.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/ui/static_map_tile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// The "when" block of the read-only event view: start/end time and full date.
///
/// Renders nothing when the event has neither a start time nor a start date.
class EventWhenBlock extends StatelessWidget {
  /// Event whose time and date are displayed.
  final MurmrEvent event;

  /// Matrix room ID of [event], forwarded to [EventCalendarButton] so the
  /// calendar-saved state can be read and toggled.
  final String roomId;

  /// Creates an [EventWhenBlock].
  ///
  /// [event] — the event being displayed.
  /// [roomId] — its Matrix room ID.
  const EventWhenBlock({super.key, required this.event, required this.roomId});

  @override
  Widget build(BuildContext context) {
    final showTime = event.startTime != null;
    final showDate = event.startDate != null;
    if (!showTime && !showDate) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showTime) ...[
          // Row with mirrored left spacer keeps the time optically centred
          // even when the calendar icon is large.
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: event.startDate != null ? 56.0 : 0.0),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Text(
                    DateFormatter.formatTimeRange(
                      event.startTime,
                      event.endTime,
                      event.hasEndTime,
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
              if (event.startDate != null) ...[
                const SizedBox(width: 8),
                EventCalendarButton(roomId: roomId, event: event),
              ],
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (showDate) ...[
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Text(
                DateFormatter.full(event.startDate!),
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
      ],
    );
  }
}

/// The "where" block of the read-only event view: the location name, tappable
/// to open the map, and a static map tile underneath.
///
/// Renders nothing when the event has no location.
class EventWhereBlock extends StatelessWidget {
  /// Event whose location is displayed.
  final MurmrEvent event;

  /// Creates an [EventWhereBlock].
  ///
  /// [event] — the event being displayed.
  const EventWhereBlock({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final location = event.location;
    if (location == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 32),
        GestureDetector(
          onTap: () => launchMapsForLocation(location),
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
                      location.shortName,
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
            lat: location.lat,
            lng: location.lng,
            height: 160,
          ),
        ),
      ],
    );
  }
}
