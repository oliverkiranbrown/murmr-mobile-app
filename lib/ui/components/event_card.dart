import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';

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
  const MurmrEventCard({
    super.key,
    required this.event,
    required this.canEdit,
    required this.hasAccepted,
    this.onAccept,
    this.onDecline,
  });

  final MurmrEvent event;
  final bool canEdit;
  final bool hasAccepted;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final showAcceptDecline = !canEdit && !hasAccepted;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFEF7E7), // cornsilk-50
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

                  // Invitees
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
                        child: event.invitedUsers.isEmpty
                            ? const Text(
                                'No one invited yet',
                                style: TextStyle(
                                  color: Color(0xFF797D86),
                                  fontSize: 13,
                                ),
                              )
                            : Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  for (final user in event.invitedUsers)
                                    _Pill(user.displayName ?? user.userId),
                                ],
                              ),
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

/// A small pill chip showing an invitee name.
class _Pill extends StatelessWidget {
  const _Pill(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF7B53B)), // soft-peach-400
      ),
      child: Text(
        name,
        style: const TextStyle(color: Color(0xFF18191B), fontSize: 12),
      ),
    );
  }
}
