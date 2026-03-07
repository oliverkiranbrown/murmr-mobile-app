import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class ConfirmEvent extends HookConsumerWidget {
  const ConfirmEvent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    /// --- Grab all the user input data from UI
    final draftEvent = ref.watch(eventDraftProvider);

    return Container(
      constraints: BoxConstraints.expand(height: MediaQuery.sizeOf(context).height),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          /// --- Main title
          AppBar(
            title: Center(child: Text('Confirm Event').h4,),
            /// --- Go back to inviting users
            leading: [
              IconButton(
                icon: Icon(Icons.chevron_left), 
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  ref.read(eventCreationPageProvider.notifier)
                     .goTo(EventDrawerPage.inviteUsers);
                },
              )
            ],
            /// --- Switch to adding friends
            trailing: [
              IconButton(
                icon: Icon(LucideIcons.send), 
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  ref.read(eventCreationPageProvider.notifier)
                     .goTo(EventDrawerPage.confirmation);
                },
              )
            ],
          ),
          SizedBox(height: 16,),

          /// --- Display the event
          Card(
            filled: true,
            fillColor: Colors.gray.shade50,
            borderRadius: const BorderRadius.all(Radius.circular(6)),
            borderColor: Colors.black.withValues(alpha: .06),
            borderWidth: 1,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// --- Title ---
                  Center(
                    child: Text(
                      draftEvent.title.isEmpty
                          ? "Untitled Event"
                          : draftEvent.title,
                    ).h3,
                  ),

                  const SizedBox(height: 12),

                  /// --- Description ---
                  if (draftEvent.description.isNotEmpty)
                    Center(
                      child: Text(
                        draftEvent.description,
                      ).muted,
                    ),

                  if (draftEvent.description.isNotEmpty)
                    const SizedBox(height: 16),

                  /// --- Divider ---
                  const Divider(),

                  const SizedBox(height: 12),

                  /// --- Start time ---
                  Row(
                    children: [
                      const Icon(Icons.play_arrow, size: 18),
                      const SizedBox(width: 8),

                      Text(
                        "Start:",
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),

                      const SizedBox(width: 8),

                      Text(
                        _formatDateTime(
                          draftEvent.startDate,
                          draftEvent.startTime,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// --- End time ---
                  if (draftEvent.hasEndTime)
                    Row(
                      children: [
                        const Icon(Icons.stop, size: 18),
                        const SizedBox(width: 8),

                        Text(
                          "End:",
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),

                        const SizedBox(width: 8),

                        Text(
                          _formatDateTime(
                            draftEvent.endDate,
                            draftEvent.endTime,
                          ),
                        ),
                      ],
                    ),

                  if (draftEvent.hasEndTime)
                    const SizedBox(height: 12),

                  /// --- Location ---
                  if (draftEvent.location.isNotEmpty) ...[
                    const Divider(),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 18),
                        const SizedBox(width: 8),

                        Expanded(
                          child: Text(
                            draftEvent.location,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                  ],

                  /// --- Invited users ---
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
                              "Invited (${draftEvent.invitedUsers.length})",
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 6),

                            if (draftEvent.invitedUsers.isEmpty)
                              const Text("No one invited yet").muted,

                            if (draftEvent.invitedUsers.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final user in draftEvent.invitedUsers)
                                    Text(
                                      user.displayName ?? user.userId,
                                    ),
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
          ),
          Spacer(),

          /// --- Send out?
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: Button(
                enabled: draftEvent.invitedUsers.isNotEmpty,
                style: const ButtonStyle(
                  variance: ButtonVariance.primary,
                  size: ButtonSize.large,
                ),
                onPressed: () {
                  ref
                    .read(murmrEventActionsProvider)
                    .sendEvent(draftEvent);
                  /// --- Event sent
                  closeDrawer(context);
                },
                child: const Center(child: Text("Send"),),
              ),
            ),
          ),

          const SizedBox(height: 12),
        ],
        
      ),
    );
  }
}

String _formatDateTime(DateTime? date, TimeOfDay? time) {
  if (date == null) return "Not set";

  final d =
      "${date.day}/${date.month}/${date.year}";

  if (time == null) return d;

  final t =
      "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";

  return "$d • $t";
}