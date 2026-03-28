import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/date_time_summary_row.dart';
import 'package:hudl_mobile_app/ui/components/location_summary_row.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Step 1 of the event creation/edit flow: title, description, date/time,
/// and location.
///
/// In **create** mode ([editRoomId] is `null`) the bottom button navigates to
/// the invite step. In **edit** mode it calls [murmrEventActionsProvider]
/// `.updateEvent` on the existing room and closes the drawer.
///
/// [editRoomId] — Matrix room ID of the event being edited, or `null` for a
///   new event.
class InputEventDetails extends HookConsumerWidget {
  /// Creates an [InputEventDetails].
  ///
  /// [editRoomId] — when non-null, saving calls `updateEvent` instead of
  ///   navigating to the invite step.
  const InputEventDetails({super.key, this.editRoomId});

  final String? editRoomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draftEvent = ref.watch(eventDraftProvider);
    final titleController = useTextEditingController(text: draftEvent.title);
    final descriptionController = useTextEditingController(
      text: draftEvent.description,
    );
    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          /// --- Main title ---
          AppBar(
            title: Center(child: Text('Create Event').h4),

            /// --- Close the drawer
            leading: [
              IconButton(
                icon: Icon(Icons.close),
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  closeDrawer(context);
                },
              ),
            ],

            /// --- Switch to adding friends
            trailing: [
              IconButton(
                icon: Icon(Icons.chevron_right),
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.inviteUsers);
                },
              ),
            ],
          ),
          //SizedBox(height: 16),

          /// --- Name and Description ---
          Card(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                /// --- Input event title
                TextField(
                  placeholder: Text('Add event name'),
                  onChanged: (value) {
                    ref.read(eventDraftProvider.notifier).setTitle(value);
                  },
                  controller: titleController,
                ),
                SizedBox(height: 8),

                /// --- Input event description
                TextArea(
                  textAlignVertical: TextAlignVertical.top,
                  placeholder: Text('Add event description (optional)'),
                  // Let the text area grow vertically with content up to constraints.
                  expandableHeight: true,
                  // Start with a taller initial height to show multiple lines.
                  initialHeight: 80,
                  onChanged: (value) {
                    ref.read(eventDraftProvider.notifier).setDescription(value);
                  },
                  controller: descriptionController,
                ),
              ],
            ),
          ),
          SizedBox(height: 24),

          /// --- Date and time (summary row + dialog) ---
          const DateTimeSummaryRow(),
          SizedBox(height: 16),

          /// --- Event location (summary row + dialog) ---
          const LocationSummaryRow(),
          const SizedBox(height: 24),

          /// In edit mode: save changes to the existing room and close.
          /// In create mode: navigate to the invite step.
          if (editRoomId != null)
            SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: Button(
                  style: const ButtonStyle(
                    variance: ButtonVariance.primary,
                    size: ButtonSize.large,
                  ),
                  onPressed: () {
                    ref
                        .read(murmrEventActionsProvider)
                        .updateEvent(editRoomId!, draftEvent);
                    closeDrawer(context);
                  },
                  child: const Center(child: Text('Update Event')),
                ),
              ),
            )
          else
            Card(
              padding: const EdgeInsets.all(24),
              child: Button(
                style: const ButtonStyle(
                  variance: ButtonVariance.secondary,
                  size: ButtonSize.normal,
                ),
                onPressed: () {
                  ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.inviteUsers);
                },
                child: Text('Invite Friends').h4,
              ),
            ),
        ],
      ),
    );
  }
}
