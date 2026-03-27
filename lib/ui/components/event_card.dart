import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/event_overlay.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class MurmrEventCard extends StatelessWidget {
  const MurmrEventCard({
    super.key,
    required this.event,
    required this.roomId,
    required this.canEdit,
    required this.hasAccepted,
    this.onAccept,
    this.onDecline,
    this.onCancel,
  });

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;
  final bool hasAccepted;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final showAcceptDecline = !canEdit && !hasAccepted;

    return shadcn.Card(
      filled: true,
      fillColor: shadcn.Colors.gray.shade50,
      borderRadius: const BorderRadius.all(Radius.circular(6)),
      borderColor: hasAccepted
          ? Colors.orange.withValues(alpha: .5)
          : Colors.black.withValues(alpha: .06),
      borderWidth: hasAccepted ? 2 : 1,
      child: Column(
        children: [
          /// Full column with padding
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// --- Title row with bin icon (left) and edit icon (right)
                Stack(
                  children: [
                    Center(
                      child: Text(
                        event.title.isEmpty ? "Untitled Event" : event.title,
                      ).h3,
                    ),
                    if (canEdit)
                      Positioned(
                        left: 0,
                        top: 0,
                        child: IconButton(
                          icon: Icon(Icons.delete_outline, size: 16),
                          onPressed: () {
                            shadcn.showDialog(
                              context: context,
                              builder: (context) {
                                return _CancelEventDialog(onConfirm: onCancel);
                              },
                            );
                          },
                        ),
                      ),
                    if (canEdit)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton(
                          icon: Icon(Icons.edit, size: 16),
                          onPressed: () {
                            shadcn.showDialog(
                              context: context,
                              fullScreen: true,
                              barrierColor: Colors.black54,
                              builder: (context) {
                                return ProviderScope(
                                  overrides: [
                                    eventDraftProvider.overrideWith(() {
                                      final notifier = EventDraftNotifier();
                                      notifier.setInitialEvent(event);
                                      return notifier;
                                    }),
                                  ],
                                  child: MurmrOverlayEventCard(
                                    event: event,
                                    roomId: roomId,
                                    canEdit: canEdit,
                                    hasAccepted: hasAccepted,
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 12),

                /// --- Description
                if (event.description.isNotEmpty)
                  Center(child: Text(event.description).muted),

                if (event.description.isNotEmpty) const SizedBox(height: 16),

                const Divider(),
                const SizedBox(height: 12),

                /// --- Start
                Row(
                  children: [
                    const Icon(Icons.play_arrow, size: 18),
                    const SizedBox(width: 8),
                    const Text(
                      "Start:",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 8),
                    Text(formatDateTime(event.startDate, event.startTime)).mono,
                  ],
                ),

                const SizedBox(height: 10),

                /// --- End
                if (event.hasEndTime)
                  Row(
                    children: [
                      const Icon(Icons.stop, size: 18),
                      const SizedBox(width: 8),
                      const Text(
                        "End:",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      Text(formatDateTime(event.endDate, event.endTime)).mono,
                    ],
                  ),

                if (event.hasEndTime) const SizedBox(height: 12),

                /// --- Location
                if (event.location != null) ...[
                  const Divider(),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 18),
                      const SizedBox(width: 8),

                      Expanded(child: Text(event.location!.displayName)),
                    ],
                  ),

                  const SizedBox(height: 12),
                ],

                /// --- Invitees
                const Divider(),
                const SizedBox(height: 12),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.group, size: 18),
                    const SizedBox(width: 8),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Invited (${event.invitedUsers.length})",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ).mono,

                          const SizedBox(height: 6),

                          if (event.invitedUsers.isEmpty)
                            const Text("No one invited yet").muted,

                          if (event.invitedUsers.isNotEmpty)
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final user in event.invitedUsers)
                                  Text(user.displayName ?? user.userId),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          /// --- Accept / Decline buttons for invitees
          if (showAcceptDecline) ...[
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onDecline,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Center(
                        child: Text(
                          "Decline",
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 28, child: VerticalDivider(width: 1)),
                Expanded(
                  child: InkWell(
                    onTap: onAccept,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Center(
                        child: Text(
                          "Accept",
                          style: TextStyle(
                            color: Colors.orange.shade800,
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
    );
  }
}

class _CancelEventDialog extends StatelessWidget {
  const _CancelEventDialog({required this.onConfirm});

  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return shadcn.AlertDialog(
      title: const Text("Cancel Event"),
      content: const Text(
        "Are you sure you want to cancel this event? All invitees will be removed.",
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("No, keep it"),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            onConfirm?.call();
          },
          child: Text(
            "Yes, cancel event",
            style: TextStyle(color: Colors.red.shade700),
          ),
        ),
      ],
    );
  }
}
