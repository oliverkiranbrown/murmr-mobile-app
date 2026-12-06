import 'dart:io';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/calendar_store.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:url_launcher/url_launcher.dart';

/// The calendar icon on the event screen: adds the event to the device
/// calendar on first tap, then opens the calendar app.
///
/// Owns the whole concern — the [CalendarStore] lookup that survives app
/// restarts, the permission dance and the after-the-fact snackbars — so the
/// event body stays about layout.
class EventCalendarButton extends StatefulWidget {
  /// Creates the calendar button for [event].
  const EventCalendarButton({
    super.key,
    required this.event,
    required this.roomId,
  });

  /// The event being saved.
  final MurmrEvent event;

  /// Matrix room ID, used to persist the saved state per event.
  final String roomId;

  @override
  State<EventCalendarButton> createState() => _EventCalendarButtonState();
}

class _EventCalendarButtonState extends State<EventCalendarButton> {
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
    return GestureDetector(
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
    );
  }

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
