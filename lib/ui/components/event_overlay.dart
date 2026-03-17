import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/compact_date_picker.dart';
import 'package:hudl_mobile_app/ui/components/compact_time_picker.dart';
import 'package:hudl_mobile_app/ui/components/date_time_row.dart';
import 'package:hudl_mobile_app/utils/datetime_formatter.dart';
import 'package:hudl_mobile_app/utils/murmr_event.dart';
import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class MurmrOverlayEventCard extends StatelessWidget {
  const MurmrOverlayEventCard({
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
    final size = MediaQuery.sizeOf(context);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: size.width * 0.9,
          height: size.height * 0.9,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              _Header(canEdit: canEdit),
              const Divider(height: 1),
              Expanded(
                child: MurmrOverlayEventBody(
                  event: event,
                  roomId: roomId,
                  canEdit: canEdit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.canEdit});

  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 14,
      ),
      child: Row(
        children: [
          const SizedBox(width: 40),

          Expanded(
            child: Center(
              /// Different tuitle based on edit/view mode
              child: Text(
                canEdit ? "Edit Event" : "View Details",
              ).h3,
            ),
          ),

          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class MurmrOverlayEventBody extends HookConsumerWidget {
  const MurmrOverlayEventBody({
    super.key,
    required this.event,
    required this.roomId,
    required this.canEdit,
  });

  final MurmrEvent event;
  final String roomId;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(eventDraftProvider);

    final titleController = useTextEditingController();
    final descriptionController = useTextEditingController();
    final locationController = useTextEditingController();

    useEffect(() {
      titleController.text = draft.title;
      descriptionController.text = draft.description;
      locationController.text = draft.location;
      return null;
    }, []);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// Title
          if (canEdit)
            shadcn.TextField(
              placeholder: Text(draft.title),
              controller: titleController,
              onChanged: (v) {
                ref.read(eventDraftProvider.notifier)
                   .setTitle(v);
              },
            )
          else
            Center(child: Text(event.title).h3),

          const SizedBox(height: 20),

          /// Description
          if (canEdit)
            shadcn.TextArea(
              controller: descriptionController,
              expandableHeight: true,
              initialHeight: 120,
              onChanged: (v) {
                ref.read(eventDraftProvider.notifier)
                   .setDescription(v);
              },
              placeholder: Text(event.description),
            )
          else
            Center(
              child: Text(
                draft.description.isEmpty
                    ? "No description"
                    : draft.description,
              ).muted,
            ),

          const SizedBox(height: 12),

          /// Metadata card
          shadcn.Card(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [

                /// --- Date and Time Block
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// --- Start ---
                    DateTimeRow(
                      label: "Start",
                      datePicker: CompactDatePicker(
                        value: draft.startDate,
                        mode: shadcn.PromptMode.dialog,
                        stateBuilder: (date) {
                          if (date.isBefore(DateTime.now())) {
                            return shadcn.DateState.disabled;
                          }
                          return shadcn.DateState.enabled;
                        },
                        onChanged: (value) {
                          /// --- Update provider
                          ref.read(eventDraftProvider.notifier)
                            .setStartDate(value!);
                        },
                        placeholder: const Text('Date'),
                        enabled: canEdit,
                      ),
                      timePicker: CompactTimePicker(
                        value: event.startTime,
                        mode: shadcn.PromptMode.dialog,
                        onChanged: (value) {
                          /// --- Update provider
                          ref.read(eventDraftProvider.notifier)
                            .setStartTime(value!);
                        },
                        placeholder: const Text("Time"),
                        enabled: canEdit,
                      ),
                    ),

                    const SizedBox(height: 16),

                    /// --- End (Animated Expansion) ---
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      child: event.hasEndTime
                          ? Column(
                              children: [
                                DateTimeRow(
                                  label: "End",
                                  datePicker: CompactDatePicker(
                                    value: draft.endDate,
                                    mode: shadcn.PromptMode.dialog,
                                    stateBuilder: (date) {
                                      if (date.isBefore(DateTime.now())) {
                                        return shadcn.DateState.disabled;
                                      }
                                      return shadcn.DateState.enabled;
                                    },
                                    onChanged: (value) {
                                      /// --- Update provider
                                      ref.read(eventDraftProvider.notifier)
                                        .setEndDate(value!);
                                    },
                                    placeholder: const Text('Date'),
                                    enabled: canEdit,
                                  ),
                                  timePicker: CompactTimePicker(
                                    value: draft.endTime,
                                    mode: shadcn.PromptMode.dialog,
                                    onChanged: (value) {
                                      /// --- Update provider
                                      ref.read(eventDraftProvider.notifier)
                                        .setEndTime(value!);
                                    },
                                    placeholder: const Text("Time"),
                                    enabled: canEdit,
                                  ),
                                ),
                              ],
                            )
                          : const SizedBox(),
                    ),
                    SizedBox(height: 8,),
                      
                    
                    /// --- Toggle ---  
                    if (canEdit)
                      Column(
                        children: [
                          const SizedBox(height: 12,),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  draft.hasEndTime
                                  ? "Remove end time" 
                                  : "Add end time",
                                  style: TextStyle(fontSize: 14),
                                ),
                              ),
                              Switch(
                                value: draft.hasEndTime,
                                onChanged: (_) {
                                  /// Optional end time visible
                                  ref.read(eventDraftProvider.notifier)
                                    .toggleEndTime();
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      )
                  ],
                ),
                


                /// --- Location
                if (draft.location.isNotEmpty) ...[
                  const Divider(),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 18),
                      const SizedBox(width: 8),

                      Expanded(
                        child: shadcn.TextField(
                          controller: locationController,
                          onChanged: (v) {
                            draft.copyWith(location: v);
                          },
                          placeholder: Text(draft.location),
                          enabled: canEdit,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  /// --- Send out event update?
                  if (canEdit)
                    SafeArea(
                      top: false,
                      child: SizedBox(
                        width: double.infinity,
                        child: shadcn.Button(
                          style: const shadcn.ButtonStyle(
                            variance: shadcn.ButtonVariance.primary,
                            size: shadcn.ButtonSize.large,
                          ),
                          onPressed: () {

                            print("EVENT JSON:");
                            print(draft.toJson());
                            print("JSON types:");
                            draft.toJson().forEach((k, v) {
                              print("$k -> ${v.runtimeType} : $v");
                            });
                            ref
                              .read(murmrEventActionsProvider)
                              .updateEvent(roomId, draft);
                            Navigator.pop(context);
                          },
                          child: const Center(child: Text("Update"),),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),
                ],
                
                
              ],
            ),
          ),
        ],
      ),
    );
  }
}