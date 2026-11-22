import 'dart:io';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/home/date_time_summary_row.dart';
import 'package:murmr_mobile_app/app/features/home/location_summary_row.dart';
import 'package:murmr_mobile_app/shared/calendar_store.dart';
import 'package:murmr_mobile_app/shared/datetime_formatter.dart';
import 'package:murmr_mobile_app/shared/event_share.dart';
import 'package:murmr_mobile_app/shared/maps_launcher.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/contact_providers.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_detail_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/ui/friend_picker_list.dart';
import 'package:murmr_mobile_app/shared/ui/rsvp_pill_strip.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:murmr_mobile_app/shared/ui/static_map_tile.dart';
import 'package:murmr_mobile_app/shared/ui/warning_popup.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:url_launcher/url_launcher.dart';

/// Full-screen event detail page.
///
/// Wraps its content in a [ProviderScope] that pre-fills [eventDraftProvider]
/// with the current event, so the inline edit form is ready without any
/// extra setup at the call site.
///
/// The inner [_EventScreenBody] manages a local `isEditing` flag:
/// - **View mode**: read-only details over the blurred background.
/// - **Edit mode**: a near-opaque frosted pane with all fields editable inline.
///
/// [roomId] — Matrix room ID for this event.
/// [event] — Current event data shown on entry.
/// [canEdit] — `true` when the current user is the event creator.
/// [hasAccepted] — `true` when the current user has already joined the room.
class EventScreen extends StatelessWidget {
  /// Creates an [EventScreen].
  ///
  /// [roomId] — Matrix room ID of the event.
  /// [event] — Current event data.
  /// [canEdit] — Whether the current user is the creator.
  /// [hasAccepted] — Whether the current user has already joined.
  const EventScreen({
    super.key,
    required this.roomId,
    required this.event,
    required this.canEdit,
    required this.hasAccepted,
  });

  final String roomId;
  final MurmrEvent event;
  final bool canEdit;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context) {
    // Pre-fill the draft so it is ready when the user enters edit mode.
    return ProviderScope(
      overrides: [
        eventDraftProvider.overrideWith(() {
          final notifier = EventDraftNotifier();
          notifier.setInitialEvent(event);
          return notifier;
        }),
      ],
      child: _EventScreenBody(
        roomId: roomId,
        event: event,
        canEdit: canEdit,
        hasAccepted: hasAccepted,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Body — manages edit/view toggle
// ---------------------------------------------------------------------------

/// Inner widget that owns the [isEditing] flag and lays out the screen.
class _EventScreenBody extends HookConsumerWidget {
  const _EventScreenBody({
    required this.roomId,
    required this.event,
    required this.canEdit,
    required this.hasAccepted,
  });

  final String roomId;
  final MurmrEvent event;
  final bool canEdit;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEditing = useState(false);
    // Grab the live event - rebuilds on matrix sync
    final liveEvent = ref.watch(eventDetailProvider(roomId));
    final displayEvent = liveEvent.value ?? event;

    return Scaffold(
      backgroundColor: const Color(0xFFFEF6E7), // soft-peach-50
      body: SafeArea(
        child: Column(
          children: [
            _EventScreenHeader(
              isEditing: isEditing.value,
              canEdit: canEdit,
              hasAccepted: hasAccepted,
              onClose: isEditing.value
                  ? () => isEditing.value = false
                  : () => Navigator.pop(context),
              onDelete: canEdit && !isEditing.value
                  ? () => showConfirmDialog(
                      context: context,
                      title: 'Cancel Event',
                      description:
                          'Are you sure you want to cancel this event? All invitees will be removed.',
                      confirmLabel: 'Yes, cancel event',
                      cancelLabel: 'No, keep it',
                      onConfirm: () {
                        Navigator.pop(context);
                        ref.read(murmrEventActionsProvider).cancelEvent(roomId);
                      },
                    )
                  : null,
            ),
            const Divider(
              height: 1,
              color: Color(0xFFFBDA9D),
            ), // soft-peach-200

            Expanded(
              child: isEditing.value
                  ? _EditBody(event: event)
                  : _ViewBody(
                      event: displayEvent,
                      canEdit: canEdit,
                      roomId: roomId,
                    ),
            ),

            const Divider(height: 1, color: Color(0xFFFBDA9D)),

            if (canEdit)
              isEditing.value
                  ? _EditBottomBar(
                      roomId: roomId,
                      originalEvent: event,
                      onCancel: () => isEditing.value = false,
                    )
                  : _CreatorBottomBar(
                      roomId: roomId,
                      eventTitle: event.title,
                      event: displayEvent,
                      onEdit: () => isEditing.value = true,
                    )
            else
              _InviteeBottomBar(roomId: roomId, hasAccepted: hasAccepted),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

/// Top bar: optional delete bin (creator, view mode only) • centred title • X close.
///
/// In edit mode the X exits edit mode (returning to view mode) rather than
/// closing the screen. In view mode the X pops the route.
/// The bin is hidden in edit mode — cancelling edits is done via the bottom
/// bar's "Cancel" button.
///
/// [isEditing] — hides the bin when `true`.
/// [canEdit] — whether the current user is the creator.
/// [hasAccepted] — used to pick the view-mode title text.
/// [onClose] — called when the X is tapped; behaviour differs by mode.
/// [onDelete] — fires after user confirms deletion; `null` hides the bin.
class _EventScreenHeader extends StatelessWidget {
  const _EventScreenHeader({
    required this.isEditing,
    required this.canEdit,
    required this.hasAccepted,
    required this.onClose,
    this.onDelete,
  });

  final bool isEditing;
  final bool canEdit;
  final bool hasAccepted;
  final VoidCallback onClose;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    /// String flag to tell user what they can do
    final pageStatus = isEditing
        ? 'Editing Event'
        : canEdit
        ? 'Your Event'
        : hasAccepted
        ? 'Event Details'
        : "You're Invited";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          if (canEdit && !isEditing)
            IconButton(
              iconSize: 18,
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(),
              icon: const Icon(Icons.delete_outline, color: Color(0xFFB0B4BC)),
              onPressed: onDelete,
            )
          else
            const SizedBox(width: 30),

          Expanded(
            child: Center(
              child: Text(
                pageStatus,
                style: const TextStyle(
                  color: Color(0xFFB0B4BC),
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),

          IconButton(
            iconSize: 18,
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.close, color: Color(0xFFB0B4BC)),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// View body
// ---------------------------------------------------------------------------

/// Read-only event details rendered over the blurred background.
///
/// [event] — current event data.
/// [canEdit] — `true` when the current user is the organiser; organisers
///   always see the full RSVP breakdown regardless of [MurmrEvent.rsvpVisibility].
/// [roomId] — Matrix room ID, used to persist the calendar-saved state via
///   [CalendarStore] so the button shows "View in calendar" on future opens.
class _ViewBody extends StatefulWidget {
  const _ViewBody({
    required this.event,
    required this.canEdit,
    required this.roomId,
  });

  final MurmrEvent event;
  final bool canEdit;
  final String roomId;

  @override
  State<_ViewBody> createState() => _ViewBodyState();
}

class _ViewBodyState extends State<_ViewBody> {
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
          const _SectionHeading("Who's Coming?"),
          const SizedBox(height: 16),
          RsvpPillStrip(event: widget.event, canEdit: widget.canEdit),

          if (widget.canEdit) ...[
            const SizedBox(height: 24),
            _PublicLinkToggle(roomId: widget.roomId, event: widget.event),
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
class _PublicLinkToggle extends ConsumerWidget {
  const _PublicLinkToggle({required this.roomId, required this.event});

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

// ---------------------------------------------------------------------------
// Edit body
// ---------------------------------------------------------------------------

/// Inline edit form: title, description, date/time, location, and invitees.
///
/// Sits on a near-opaque white frosted pane so shadcn form components (which
/// expect a light background) render correctly. Reads from and writes to
/// [eventDraftProvider]. Text controllers are seeded once from [event] so the
/// fields show the current values; [onChanged] keeps the draft provider in sync.
///
/// The invitees section shows a bounded-height [FriendPickerList] so it can
/// render inside the outer [SingleChildScrollView].
///
/// [event] — original event, used to seed the text controllers once.
class _EditBody extends HookConsumerWidget {
  const _EditBody({required this.event});

  final MurmrEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);
    final notifier = ref.read(eventDraftProvider.notifier);

    final titleController = useTextEditingController(text: event.title);
    final descController = useTextEditingController(text: event.description);

    final asyncContacts = ref.watch(contactsProvider);
    final invitedIds = draft.invitedUsers
        .map((u) => u.userId)
        .whereType<String>()
        .toSet();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title ──────────────────────────────────────────────────
          shadcn.TextField(
            placeholder: const Text('Event title'),
            controller: titleController,
            onChanged: notifier.setTitle,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),

          const SizedBox(height: 12),

          // ── Description ────────────────────────────────────────────
          shadcn.TextArea(
            controller: descController,
            expandableHeight: true,
            initialHeight: 80,
            placeholder: const Text('Add description (optional)'),
            onChanged: notifier.setDescription,
          ),

          const SizedBox(height: 16),

          // ── Date / time ────────────────────────────────────────────
          const DateTimeSummaryRow(),

          const SizedBox(height: 12),

          // ── Location ───────────────────────────────────────────────
          const LocationSummaryRow(),

          const SizedBox(height: 24),

          // ── Invitees ───────────────────────────────────────────────
          const Text(
            'Invitees',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          // FriendPickerList uses ListView internally so it needs a
          // bounded height when placed inside SingleChildScrollView.
          SizedBox(
            height: 280,
            child: asyncContacts.when(
              data: (contacts) => FriendPickerList(
                contacts: contacts,
                selectedIds: invitedIds,
                onToggle: notifier.toggleInvite,
              ),
              error: (e, _) =>
                  Center(child: Text('Could not load contacts: $e')),
              loading: () => const Center(child: CircularProgressIndicator()),
            ),
          ),

          const SizedBox(height: 16),

          // ── RSVP visibility ────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Show RSVP breakdown to attendees',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Attendees can see who accepted, declined, or is pending',
                      style: TextStyle(fontSize: 12, color: Color(0xFF797D86)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              shadcn.Switch(
                value: draft.rsvpVisibility,
                onChanged: notifier.setRsvpVisibility,
              ),
            ],
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom action bars
// ---------------------------------------------------------------------------

/// Bottom bar shown to the event creator in view mode.
///
/// The LHS pencil button enters inline edit mode. The RHS share button opens
/// the event share sheet, pre-filled with this event's shareable link.
///
/// [roomId] — Matrix room ID used to generate the event share URL.
/// [eventTitle] — event title used to personalise the share message.
/// [event] — full event data forwarded to the share sheet so the "Add to
///   calendar" option can populate native calendar fields.
/// [onEdit] — callback to enter edit mode.
class _CreatorBottomBar extends ConsumerWidget {
  const _CreatorBottomBar({
    required this.roomId,
    required this.eventTitle,
    required this.event,
    required this.onEdit,
  });

  final String roomId;
  final String eventTitle;
  final MurmrEvent event;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: onEdit,
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Icon(shadcn.BootstrapIcons.pencil, size: 16)],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: () async {
                  // Never construct or show the share URL while the public
                  // link is off — see eventPublicLinkStateEventType.
                  if (!event.isPubliclyShared) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Turn on "Public link" above to share this event.',
                        ),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    return;
                  }

                  final url = eventShareUrl(roomId);

                  if (!context.mounted) return;
                  await showShareSheet(
                    context,
                    url: url,
                    message: eventShareMessage(url, eventTitle),
                    title: 'Share event',
                    displayUrl: eventShareDisplayUrl(roomId),
                  );
                },
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Icon(shadcn.BootstrapIcons.share, size: 16)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom bar shown to the creator while in edit mode.
///
/// "Update" persists metadata via [murmrEventActionsProvider.updateEvent] and
/// invites any newly selected users via [murmrEventActionsProvider.inviteUsersToEvent],
/// then pops the route.
///
/// "Cancel" discards changes and returns to view mode via [onCancel].
///
/// [roomId] — Matrix room ID of the event to update.
/// [originalEvent] — Event data before editing, used to diff new invitees.
/// [onCancel] — Exits edit mode without saving.
class _EditBottomBar extends ConsumerWidget {
  const _EditBottomBar({
    required this.roomId,
    required this.originalEvent,
    required this.onCancel,
  });

  final String roomId;
  final MurmrEvent originalEvent;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);
    final actions = ref.read(murmrEventActionsProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: onCancel,
                child: const Center(child: Text('Cancel')).h4,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: shadcn.Button(
                style: const shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.primary,
                  size: shadcn.ButtonSize.large,
                ),
                onPressed: () {
                  // Update event metadata.
                  actions.updateEvent(roomId, draft);

                  // Invite only users who weren't already in the room.
                  final originalIds = originalEvent.invitedUsers
                      .map((u) => u.userId)
                      .whereType<String>()
                      .toSet();
                  final newInvitees = draft.invitedUsers
                      .where((u) => !originalIds.contains(u.userId))
                      .toList();
                  if (newInvitees.isNotEmpty) {
                    actions.inviteUsersToEvent(roomId, newInvitees);
                  }

                  // Return to view mode rather than closing the screen.
                  onCancel();
                },
                child: const Center(child: Text('Update')).h4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom bar shown to invitees: Accept/Decline when pending, Withdraw when
/// already accepted.
///
/// [roomId] — Matrix room ID of the event.
/// [hasAccepted] — Whether the current user has already joined.
class _InviteeBottomBar extends ConsumerWidget {
  const _InviteeBottomBar({required this.roomId, required this.hasAccepted});

  final String roomId;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(murmrEventActionsProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: hasAccepted
            ? SizedBox(
                width: double.infinity,
                child: shadcn.Button(
                  style: const shadcn.ButtonStyle(
                    variance: shadcn.ButtonVariance.secondary,
                    size: shadcn.ButtonSize.large,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    actions.declineEvent(roomId);
                  },
                  child: Text(
                    'Withdraw RSVP',
                    style: TextStyle(color: Colors.red.shade700),
                  ).center().h4,
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: shadcn.IconButton(
                      variance: shadcn.ButtonVariance.destructive,
                      icon: const Icon(Icons.cancel),
                      onPressed: () {
                        Navigator.pop(context);
                        actions.declineEvent(roomId);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: shadcn.IconButton(
                      variance: shadcn.ButtonVariance.primary,
                      icon: const Icon(shadcn.BootstrapIcons.check),
                      onPressed: () {
                        Navigator.pop(context);
                        actions.acceptEvent(roomId);
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small shared widgets
// ---------------------------------------------------------------------------

/// A small uppercase section heading rendered in muted white.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Color(0xFF797D86),
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
      ),
    );
  }
}
