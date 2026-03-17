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
  });

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return shadcn.Card(
      filled: true,
      fillColor: shadcn.Colors.gray.shade50,
      borderRadius: const BorderRadius.all(Radius.circular(6)),
      borderColor: Colors.black.withValues(alpha: .06),
      borderWidth: 1,
      child: Column(
          children: [
            /// --- Edit button (creator only)
            
            
            /// Full column with padding
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  

                  /// --- Title
                  Stack(
                    children: [
                      Center(
                        child: Text(
                          event.title.isEmpty ? "Untitled Event" : event.title,
                        ).h3,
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
                                  return MurmrOverlayEventCard(event: event, roomId: roomId, canEdit: canEdit);
                                }
                              );
                            }, 
                          )
                        ),
                    ],
                  ),
                  

                  const SizedBox(height: 12),

                  /// --- Description
                  if (event.description.isNotEmpty)
                    Center(
                      child: Text(event.description).muted,
                    ),

                  if (event.description.isNotEmpty)
                    const SizedBox(height: 16),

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
                      Text(formatDateTime(event.startDate, event.startTime)),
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
                        Text(formatDateTime(event.endDate, event.endTime)),
                      ],
                    ),

                  if (event.hasEndTime)
                    const SizedBox(height: 12),

                  /// --- Location
                  if (event.location.isNotEmpty) ...[
                    const Divider(),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 18),
                        const SizedBox(width: 8),

                        Expanded(
                          child: Text(event.location),
                        ),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),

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
              )
            ),
          ]
        )
    );
  }
}