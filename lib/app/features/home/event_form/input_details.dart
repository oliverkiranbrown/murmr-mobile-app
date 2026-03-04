import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/app/features/home/event_form_provider.dart';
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

    final endTimeToggle = ref.watch(endTimeToggleProvider);
    final startDate = ref.watch(startDateProvider);
    final endDate = ref.watch(endDateProvider);
    DateTime? _date;
    TimeOfDay? _time;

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
                TextField(placeholder: Text('Add event name', ),),
                SizedBox(height: 8,),
                TextArea(
                  textAlignVertical: TextAlignVertical.top,
                  placeholder: Text('Add event description (optional)'),
                  // Let the text area grow vertically with content up to constraints.
                  expandableHeight: true,
                  // Start with a taller initial height to show multiple lines.
                  initialHeight: 80,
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
                    value: startDate,
                    mode: PromptMode.dialog,
                    stateBuilder: (date) {
                      if (date.isBefore(DateTime.now())) {
                        return DateState.disabled;
                      }
                      return DateState.enabled;
                    },
                    onChanged: (value) {
                      ref.read(startDateProvider.notifier).set(value!);
                    },
                    placeholder: const Text('Date'),
                  ),
                  timePicker: CompactTimePicker(
                    value: _time,
                    mode: PromptMode.dialog,
                    onChanged: (value) {
                      // TODO
                    },
                    placeholder: const Text("Time"),
                  ),
                ),

                const SizedBox(height: 16),

                /// --- End (Animated Expansion) ---
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  child: endTimeToggle
                      ? Column(
                          children: [
                            _DateTimeRow(
                              label: "End",
                              datePicker: CompactDatePicker(
                                value: endDate,
                                mode: PromptMode.dialog,
                                stateBuilder: (date) {
                                  if (date.isBefore(DateTime.now())) {
                                    return DateState.disabled;
                                  }
                                  return DateState.enabled;
                                },
                                onChanged: (value) {
                                  ref.read(endDateProvider.notifier).set(value!);
                                },
                                placeholder: const Text('Date'),
                              ),
                              timePicker: CompactTimePicker(
                                value: _time,
                                mode: PromptMode.dialog,
                                onChanged: (value) {
                                  // TODO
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
                        endTimeToggle 
                        ? "Remove end time" 
                        : "Add end time",
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                    Switch(
                      value: endTimeToggle,
                      onChanged: (_) {
                        ref.read(endTimeToggleProvider.notifier).toggle();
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
                TextField(placeholder: Text(
                  'Event location'
                ))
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