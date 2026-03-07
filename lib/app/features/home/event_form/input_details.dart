import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import '../../../../ui/components/compact_date_picker.dart';
import '../../../../ui/components/compact_time_picker.dart';

const double _inputHeight = 42;
const double _labelWidth = 55;

/// Fill up this form baby! 
/// 
/// Please write docstrings so can both know what's 
/// going on <3
class InputEventDetails extends HookConsumerWidget {
  const InputEventDetails({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final draftEvent = ref.watch(eventDraftProvider);
    final titleController = useTextEditingController(
      text: draftEvent.title
    );
    final descriptionController = useTextEditingController(
      text: draftEvent.description
    );
    final locationController = useTextEditingController(
      text: draftEvent.location
    );

    return Container(
      constraints: BoxConstraints.expand(height: MediaQuery.sizeOf(context).height),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          /// --- Main title ---
          AppBar(
            title: Center(child: Text('Create Event').h4,),
            /// --- Close the drawer
            leading: [
              IconButton(
                icon: Icon(Icons.close), 
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  closeDrawer(context);
                },
              )
            ],
            /// --- Switch to adding friends
            trailing: [
              IconButton(
                icon: Icon(Icons.chevron_right), 
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  ref.read(eventCreationPageProvider.notifier)
                     .goTo(EventDrawerPage.inviteUsers);
                },
              )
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
                  placeholder: Text('Add event name', ),
                  onChanged: (value) {
                    ref.read(eventDraftProvider.notifier)
                       .setTitle(value);
                  },
                  controller: titleController,
                ),
                SizedBox(height: 8,),
                /// --- Input event description
                TextArea(
                  textAlignVertical: TextAlignVertical.top,
                  placeholder: Text('Add event description (optional)'),
                  // Let the text area grow vertically with content up to constraints.
                  expandableHeight: true,
                  // Start with a taller initial height to show multiple lines.
                  initialHeight: 80,
                  onChanged: (value) {
                    ref.read(eventDraftProvider.notifier)
                       .setDescription(value);
                  },
                  controller: descriptionController,
                )
              ],
            ),
          ),
          SizedBox(height: 24),

          /// --- Date and time block --- 
          Card(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// --- Start ---
                _DateTimeRow(
                  label: "Start",
                  datePicker: CompactDatePicker(
                    value: draftEvent.startDate,
                    mode: PromptMode.dialog,
                    stateBuilder: (date) {
                      if (date.isBefore(DateTime.now())) {
                        return DateState.disabled;
                      }
                      return DateState.enabled;
                    },
                    onChanged: (value) {
                      /// --- Update provider
                      ref.read(eventDraftProvider.notifier)
                         .setStartDate(value!);
                    },
                    placeholder: const Text('Date'),
                  ),
                  timePicker: CompactTimePicker(
                    value: draftEvent.startTime,
                    mode: PromptMode.dialog,
                    onChanged: (value) {
                      /// --- Update provider
                      ref.read(eventDraftProvider.notifier)
                         .setStartTime(value!);
                    },
                    placeholder: const Text("Time"),
                  ),
                ),

                const SizedBox(height: 16),

                /// --- End (Animated Expansion) ---
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  child: draftEvent.hasEndTime
                      ? Column(
                          children: [
                            _DateTimeRow(
                              label: "End",
                              datePicker: CompactDatePicker(
                                value: draftEvent.endDate,
                                mode: PromptMode.dialog,
                                stateBuilder: (date) {
                                  if (date.isBefore(DateTime.now())) {
                                    return DateState.disabled;
                                  }
                                  return DateState.enabled;
                                },
                                onChanged: (value) {
                                  /// --- Update provider
                                  ref.read(eventDraftProvider.notifier)
                                    .setEndDate(value!);
                                },
                                placeholder: const Text('Date'),
                              ),
                              timePicker: CompactTimePicker(
                                value: draftEvent.endTime,
                                mode: PromptMode.dialog,
                                onChanged: (value) {
                                  /// --- Update provider
                                  ref.read(eventDraftProvider.notifier)
                                    .setEndTime(value!);
                                },
                                placeholder: const Text("Time"),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 8),

                /// --- Toggle ---
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        draftEvent.hasEndTime
                        ? "Remove end time" 
                        : "Add end time",
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                    Switch(
                      value: draftEvent.hasEndTime,
                      onChanged: (_) {
                        /// Optional end time visible
                        ref.read(eventDraftProvider.notifier)
                           .toggleEndTime();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 24,),

          /// --- Event location --- 
          Card(
            padding: EdgeInsets.all(24),
            child: Column(
              children: [
                TextField(
                  placeholder: Text(
                    'Event location'
                  ),
                  onChanged: (value) {
                    ref.read(eventDraftProvider.notifier)
                       .setLocation(value);
                  },
                  controller: locationController,
                )
              ],
            ),
          ),
          SizedBox(height: 24,),

          /// --- Invite Friends Button ---
          Card(
            padding: EdgeInsets.all(24),
            child: Button(
              style: ButtonStyle(
                variance: ButtonVariance.secondary,
                size: ButtonSize.normal
              ),
              onPressed: () {
                /// --- Take to [InviteFriends] ---
                ref.read(eventCreationPageProvider.notifier)
                   .goTo(EventDrawerPage.inviteUsers);
              },
              child: Text(
                'Invite Friends'
              ).h4
            ),
          )
        ],
      ),
    );
  }
}

class _DateTimeRow extends StatelessWidget {
  final String label;
  final Widget datePicker;
  final Widget timePicker;

  const _DateTimeRow({
    required this.label,
    required this.datePicker,
    required this.timePicker,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        /// Fixed label column (prevents shifting)
        SizedBox(
          width: _labelWidth,
          child: Text(
            label,
            // style: const TextStyle(
            //   fontWeight: FontWeight.w500,
            // ),
          ),
        ),

        const SizedBox(width: 20),

        /// Inputs area
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              /// Date (forced height)
              Flexible(
                flex: 3,
                child: SizedBox(
                  height: _inputHeight,
                  child: datePicker,
                ),
              ),

              const SizedBox(width: 8),

              /// Time (forced height + fixed width)
              SizedBox(
                width: 92,
                height: _inputHeight,
                child: timePicker,
              ),
            ],
          ),
        ),
      ],
    );
  }
}