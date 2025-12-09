import 'package:go_router/go_router.dart';
/// Need material here because shadcn port doesn't support floating buttons. 
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
/// alias to avoid widget conflict issues
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn; 
import '../../../utils/datetime_formatter.dart';
//import 'home_controller.dart';
import 'day_controller.dart';


class HomeScreen extends HookConsumerWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    //final listViewChoice = ref.watch(listViewFilter);
    final selectedDate = ref.watch(dayProvider);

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
      body: shadcn.ShadcnUI(
        // Column to separate the full page nav from the view
        child: Center(
          child: Text(DateFormatter.full(selectedDate)),
        ),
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
              return _buildEventCreationForm(context);
            }, 
            position: shadcn.OverlayPosition.bottom
          );
        }
      ),
    );
  }
}

Widget _buildEventCreationForm(BuildContext context) {
  return Container(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Create Event',
        ).h1,
        const SizedBox(height: 16),
        const Text('Fill this with wonder and joy plz Eddy ❤️'),
      ],
    ),
  );
}