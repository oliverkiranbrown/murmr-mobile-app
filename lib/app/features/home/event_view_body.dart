import 'dart:io';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/event_screen_header.dart';
import 'package:murmr_mobile_app/shared/calendar_store.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/maps_launcher.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/ui/rsvp_pill_strip.dart';
import 'package:murmr_mobile_app/shared/ui/static_map_tile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:url_launcher/url_launcher.dart';

/// Read-only event details rendered over the blurred background.
///
/// [event] — current event data.
/// [canEdit] — `true` when the current user is the organiser; organisers
///   always see the full RSVP breakdown regardless of [MurmrEvent.rsvpVisibility].
/// [roomId] — Matrix room ID, used to persist the calendar-saved state via
///   [CalendarStore] so the button shows "View in calendar" on future opens.
class ViewBody extends StatefulWidget {
  const ViewBody({super.key, 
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
  /// True once the event has been written to the native calendar, either this
  /// session or a previous one (restored from [CalendarStore]).
  bool _calendarAdded = false;

  /// Platform calendar event ID returned by [DeviceCalendar.instance.createEvent].
  /// Used for the Android "View in calendar" content URI.
  String? _calendarEventId;

  @override
  void initState() {
    super.initState();
    _restoreCalendarState();
  }

  /// Checks [CalendarStore] for a previously saved calendar event ID.
  ///
  /// If found, flips the button to "View in calendar" without prompting the
  /// user to add the event again.
  Future<void> _restoreCalendarState() async {
    final storedId = await CalendarStore.load(widget.roomId);
    if (storedId != null && mounted) {
      setState(() {
        _calendarAdded = true;
        _calendarEventId = storedId;
      });
    }
  }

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
                  GestureDetector(
                    onTap: _calendarAdded
                        ? () => _viewInCalendar(context)
                        : () => _addToCalendar(context),
                    child: Icon(
                      _calendarAdded
                          ? shadcn.BootstrapIcons.calendar2Plus
                          : shadcn.BootstrapIcons.calendar2,
                      size: 48,
                      color: const Color(0xFF797D86),
                    ),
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
  Future<void> _addToCalendar(BuildContext context) async {
    final status = await DeviceCalendar.instance.requestPermissions();

    if (status == CalendarPermissionStatus.denied ||
        status == CalendarPermissionStatus.restricted) {
      await DeviceCalendar.instance.openAppSettings();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Calendar access is required. Enable it in Settings.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final calendars = await DeviceCalendar.instance.listCalendars();
    final writable = calendars.where((c) => !c.readOnly).toList();
    if (writable.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No writable calendar found.')),
      );
      return;
    }

    final calendar = writable.firstWhere(
      (c) => c.isPrimary,
      orElse: () => writable.first,
    );

    // Combine the separate date and time fields into a single DateTime.
    // Default to 09:00 when no startTime is set — midnight looks like an
    // all-day event in most calendar apps and misses the alert.
    final startDate = widget.event.startDate!;
    final startTime = widget.event.startTime;
    final startDateTime = startTime != null
        ? DateTime(
            startDate.year,
            startDate.month,
            startDate.day,
            startTime.hour,
            startTime.minute,
          )
        : DateTime(startDate.year, startDate.month, startDate.day, 9, 0);

    final DateTime endDateTime;
    if (widget.event.hasEndTime && widget.event.endDate != null) {
      final endDate = widget.event.endDate!;
      final endTime = widget.event.endTime;
      endDateTime = endTime != null
          ? DateTime(
              endDate.year,
              endDate.month,
              endDate.day,
              endTime.hour,
              endTime.minute,
            )
          : DateTime(endDate.year, endDate.month, endDate.day, 10, 0);
    } else {
      endDateTime = startDateTime.add(const Duration(hours: 1));
    }

    final eventId = await DeviceCalendar.instance.createEvent(
      calendarId: calendar.id,
      title: widget.event.title.isEmpty ? 'Event' : widget.event.title,
      startDate: startDateTime,
      endDate: endDateTime,
      description: widget.event.description.isEmpty
          ? null
          : widget.event.description,
      location: widget.event.location?.displayName,
    );

    await CalendarStore.save(widget.roomId, eventId);

    if (!context.mounted) return;
    setState(() {
      _calendarAdded = true;
      _calendarEventId = eventId;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Event added to your calendar'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// Opens the native calendar app.
  ///
  /// On iOS, `calshow://` opens Apple Calendar — iOS has no public URL scheme
  /// to jump to a specific event by ID.
  /// On Android, opens the event directly via its content URI.
  Future<void> _viewInCalendar(BuildContext context) async {
    final Uri uri;
    if (Platform.isIOS) {
      uri = Uri.parse('calshow://');
    } else {
      uri = Uri.parse(
        'content://com.android.calendar/events/${_calendarEventId ?? ''}',
      );
    }

    final launched = await canLaunchUrl(uri);
    if (launched) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Creator-only switch controlling whether this event has a public,
/// unauthenticated web link.
///
/// Writes [eventPublicLinkStateEventType] immediately via
/// [MurmrEventActions.setPublicLinkEnabled] on toggle — a standalone,
/// immediate-effect action independent of the edit-draft flow.
///
/// [roomId] — the Matrix room ID of the event.
/// [event] — current event data; [MurmrEvent.isPubliclyShared] seeds the
///   switch's value.
class PublicLinkToggle extends ConsumerWidget {
  const PublicLinkToggle({super.key, required this.roomId, required this.event});

  final String roomId;
  final MurmrEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Public link',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 2),
              Text(
                'Anyone with the link can see the title, time, location, '
                'and RSVP count — not the guest list',
                style: TextStyle(fontSize: 12, color: Color(0xFF797D86)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        shadcn.Switch(
          value: event.isPubliclyShared,
          onChanged: (enabled) => ref
              .read(murmrEventActionsProvider)
              .setPublicLinkEnabled(roomId, enabled),
        ),
      ],
    );
  }
}
