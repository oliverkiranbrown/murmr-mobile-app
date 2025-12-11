// Need material here because shadcn port doesn't support floating buttons. 
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
/// alias to avoid widget conflict issues
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn; 
import '../../../utils/datetime_formatter.dart';
import 'day_controller.dart';
import 'create_event_form.dart';

class HomeScreen extends HookConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /// Current day.
    final selectedDate = ref.watch(dayProvider);
    // Initial page to view in widget body.
    final controller = PageController(initialPage: 0);

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text(DateFormatter.homeViewDate(selectedDate)).h4,
        leading: IconButton(
          icon: Icon(Icons.arrow_left),
          onPressed: () {
            ref.read(dayProvider.notifier).previousDay();
          },
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.arrow_right),
            onPressed: () {
              ref.read(dayProvider.notifier).nextDay();
            },
          ),
        ],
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
        children: [
          Center(child: Text(DateFormatter.full(selectedDate)),),
        ],
      ),
      floatingActionButton: shadcn.IconButton.primary(
        icon: Icon(Icons.add),
        shape: shadcn.ButtonShape.circle,
        size: shadcn.ButtonSize.large,
        density: shadcn.ButtonDensity.iconDense,
        onPressed: () {
          shadcn.openSheet(
            context: context, 
            builder: (context) {
              return buildEventCreationForm(context);
            }, 
            position: shadcn.OverlayPosition.bottom
          );
        }
      ),
    );
  }
}