import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';

/// Card widget that displays a summary of a murmr event in the home feed.
///
/// The pixel-art cover image fills the entire card background; a [BackdropFilter]
/// blur + dark scrim sits above it so all text is legible. Content (title,
/// times, location, invitees) is rendered in white over the frosted surface,
/// matching the event detail screen aesthetic.
///
/// When the current user has accepted the event a warm orange border is shown.
///
/// [event] — event data to display.
/// [roomId] — Matrix room ID, used to load the cover image.
/// [canEdit] — `true` when the current user created the event.
/// [hasAccepted] — `true` when the current user has joined the room.
/// [onAccept] — called when the user taps Accept.
/// [onDecline] — called when the user taps Decline.
class MurmrEventCard extends ConsumerWidget {
  /// Creates a [MurmrEventCard].
  const MurmrEventCard({
    super.key,
    required this.event,
    required this.roomId,
    required this.canEdit,
    required this.hasAccepted,
    this.onAccept,
    this.onDecline,
  });

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;
  final bool hasAccepted;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showAcceptDecline = !canEdit && !hasAccepted;
    final avatarAsync = ref.watch(roomAvatarFullProvider(roomId));
    final imageBytes = avatarAsync.asData?.value?.data;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasAccepted
              ? Colors.orange.withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.12),
          width: hasAccepted ? 2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // ── Full-bleed background ──────────────────────────────────
            Positioned.fill(
              child: imageBytes != null
                  ? Image.memory(imageBytes, fit: BoxFit.cover)
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFF6B35),
                            Color(0xFFFF8C42),
                            Color(0xFF2D1B69),
                          ],
                          stops: [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
            ),

            // ── Blur + scrim ───────────────────────────────────────────
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(color: Colors.black.withValues(alpha: 0.45)),
              ),
            ),

            // ── Content ────────────────────────────────────────────────
            Column(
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
                            color: Colors.white,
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
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],

                      _Divider(),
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
                        _Divider(),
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

                      // Invitees
                      _Divider(),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.group,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: event.invitedUsers.isEmpty
                                ? Text(
                                    'No one invited yet',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.5,
                                      ),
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
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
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
                                  color: Colors.red.shade300,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(
                        width: 1,
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: onAccept,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: Text(
                                'Accept',
                                style: TextStyle(
                                  color: Colors.orange,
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
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small private widgets
// ---------------------------------------------------------------------------

/// A subtle white divider for use over dark/blurred backgrounds.
class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.18)),
    );
  }
}

/// A single icon + label + value row, all in white.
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
        Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.75)),
        const SizedBox(width: 6),
        Text(
          '$label:',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Text(
        name,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}
