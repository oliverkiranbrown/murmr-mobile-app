// Need material here because shadcn port doesn't support floating buttons.
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/home/event_form/event_drawer.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/event_overlay.dart';
import 'package:hudl_mobile_app/ui/components/event_card.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import '../../../utils/datetime_formatter.dart';
import '../../../utils/time_view.dart';
import '../../../providers/home_providers.dart';

class HomeScreen extends HookConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /// Current day.
    final selectedDate = ref.watch(dayProvider);
    // Initial page to view in widget body.
    final controller = PageController(initialPage: 0);

    /// [TimeView] selection
    final selectedTimeView = ref.watch(timeViewProvider);

    /// [EventView] selection (map, list or timeline)
    final selectedEventView = ref.watch(eventViewProvider);

    /// Connect to matrix, grab events
    final asyncEvents = ref.watch(murmrEventsProvider);

    return Scaffold(
      appBar: AppBar(
        /// Central button which can be selected to change length view.
        title: TextButton(
          /// Update which date granularity to view events.
          onPressed: () {
            ref.read(timeViewProvider.notifier).cycle();
            print(selectedTimeView.toString());
          },

          /// Make the central title black always.
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(TextStyle(color: Colors.black)),
            foregroundColor: WidgetStatePropertyAll(Colors.black),
          ),

          /// App title text
          child: shadcn.Text(
            DateFormatter.homeViewDate(
              selectedDate,
              selectedTimeView,
              false,
            ), //, selectedTimeView),
            selectionColor: Colors.black,
          ).h4.mono,
        ),

        /// Move backwards in time
        leading: IconButton(
          icon: Icon(Icons.arrow_left),
          onPressed: () {
            if (selectedTimeView == TimeView.day) {
              ref.read(dayProvider.notifier).previousDay();
            } else if (selectedTimeView == TimeView.week) {
              ref.read(dayProvider.notifier).previousWeek();
            } else {
              ref.read(dayProvider.notifier).previousMonth();
            }
          },
        ),

        /// Move forwards in time.
        actions: [
          IconButton(
            icon: Icon(Icons.arrow_right),
            onPressed: () {
              if (selectedTimeView == TimeView.day) {
                ref.read(dayProvider.notifier).nextDay();
              } else if (selectedTimeView == TimeView.week) {
                ref.read(dayProvider.notifier).nextWeek();
              } else {
                ref.read(dayProvider.notifier).nextMonth();
              }
            },
          ),
        ],

        /// Icons to switch between views.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),

          /// Row to select event view (map / list / timeline)
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  /// Select the map view.
                  IconButton(
                    onPressed: () {
                      /// TODO: Implement map view.
                      ref.read(eventViewProvider.notifier).setMap();
                      print(selectedEventView.toString());
                    },
                    icon: Icon(shadcn.BootstrapIcons.map),
                  ),

                  /// Select the list view.
                  IconButton(
                    onPressed: () {
                      /// TODO: Implement list view.
                      ref.read(eventViewProvider.notifier).setList();
                      print(selectedEventView.toString());
                    },
                    icon: Icon(shadcn.BootstrapIcons.list),
                  ),

                  /// Select the timeline view.
                  IconButton(
                    onPressed: () {
                      /// TODO: Implement list view.
                      ref.read(eventViewProvider.notifier).setTimeline();
                      print(selectedEventView.toString());
                    },
                    icon: Icon(shadcn.BootstrapIcons.clockHistory),
                  ),
                ],
              ),
              Divider(),
            ],
          ),
        ),
      ),
      body: PageView(
        controller: controller,

        /// TODO: check this works well on mobile.
        onPageChanged: (index) {
          if (index == 1) {
            ref.read(dayProvider.notifier).nextDay();
          } else if (index == -1) {
            ref.read(dayProvider.notifier).previousDay();
          }
          // Reset page to center for endless swiping.
          controller.jumpToPage(0);
        },

        /// Main body of [HomeScreen].
        children: [
          Center(
            child: asyncEvents.when(
              data: (events) {
                return ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final (event, roomId, canEdit, hasAccepted) = events[index];
                    return Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () {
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
                        child: MurmrEventCard(
                          event: event,
                          roomId: roomId,
                          canEdit: canEdit,
                          hasAccepted: hasAccepted,
                          onAccept: () => ref
                              .read(murmrEventActionsProvider)
                              .acceptEvent(roomId),
                          onDecline: () => ref
                              .read(murmrEventActionsProvider)
                              .declineEvent(roomId),
                          onCancel: () => ref
                              .read(murmrEventActionsProvider)
                              .cancelEvent(roomId),
                        ),
                      ),
                    );
                  },
                );
              },
              error: (e, st) => Center(child: Text("Error: $e")),
              loading: () => Center(child: CircularProgressIndicator()),
            ),
          ),
        ],
      ),
      floatingActionButton: shadcn.IconButton.primary(
        icon: Icon(Icons.add),
        shape: shadcn.ButtonShape.circle,
        size: shadcn.ButtonSize.large,
        density: shadcn.ButtonDensity.iconDense,
        onPressed: () {
          shadcn.openDrawer(
            context: context,
            builder: (context) {
              return EventCreationDrawer();
            },
            position: shadcn.OverlayPosition.bottom,
          );
        },
      ),
    );
  }
}
