import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/home/event_form_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import '../../../ui/components/compact_date_picker.dart';
import '../../../ui/components/compact_time_picker.dart';

/// Fill up this form baby! 
/// 
/// Please write docstrings so can both know what's 
/// going on <3
class EventForm extends HookConsumerWidget {
  const EventForm({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final endTimeToggle = ref.watch(endTimeToggleProvider);
    final startDate = ref.watch(startDateProvider);
    final endDate = ref.watch(endDateProvider);
    DateTime? _date;
    TimeOfDay? _time;

    return Container(
      constraints: BoxConstraints.expand(height: MediaQuery.sizeOf(context).height - 100),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          
          /// --- Main title ---
          Text('Create Event').h1,
          SizedBox(height: 24),

          /// --- Name and Description --- 
          ButtonGroup.vertical(
            expands: true,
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
          SizedBox(height: 24),

          /// --- Date and time block --- 
          Card(
            child: Column(
              children: [

                /// --- First Row --- 
                Row(
                  children: [
                    Text('Start'),
                    SizedBox(width: 24,),
                    Row(
                      children: [
                        CompactDatePicker(
                          value: startDate,
                          mode: PromptMode.dialog,
                          // Disable selecting dates after "today".
                          stateBuilder: (date) {
                            if (date.isBefore(DateTime.now())) {
                              return DateState.disabled;
                            }
                            return DateState.enabled;
                          },
                          onChanged: (value) {
                            ref.read(startDateProvider.notifier).set(value!);
                          },
                          placeholder: Text('Date'),
                        ),
                        SizedBox(width: 8,),
                        CompactTimePicker(
                          value: _time,
                          mode: PromptMode.dialog,
                          onChanged: (value) {
                            /// TODO: implement this
                          },
                          placeholder: Text("Time"),
                        ),  
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 16,),

                Visibility(
                  visible: endTimeToggle,
                  child: Row(
                    children: [
                      Text('End'),
                      SizedBox(width: 36,),
                      Row(
                        children: [
                          CompactDatePicker(
                            value: endDate,
                            mode: PromptMode.dialog,
                            // Disable selecting dates after "today".
                            stateBuilder: (date) {
                              if (date.isBefore(DateTime.now())) {
                                return DateState.disabled;
                              }
                              return DateState.enabled;
                            },
                            onChanged: (value) {
                              ref.read(endDateProvider.notifier).set(value!);
                            },
                            placeholder: Text('Date'),
                          ),
                          SizedBox(width: 8,),
                          CompactTimePicker(
                            value: _time,
                            mode: PromptMode.dialog,
                            onChanged: (value) {
                              /// TODO: implement this
                            },
                            placeholder: Text("Time"),
                          ),  
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24,),

                /// --- Toggle end time --- 
                Row(
                  children: [
                    Text("Add end time"),
                    Spacer(),
                    Switch(value: endTimeToggle, onChanged: (endTimtoggle) {
                      ref.read(endTimeToggleProvider.notifier).toggle();
                    }),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 24,),

          /// --- Event location --- 
          ButtonGroup.vertical(
            expands: true,
            children: [
              TextField(placeholder: Text('Event location', ),),
            ],
          ),
        ],
      ),
    );
  }
}