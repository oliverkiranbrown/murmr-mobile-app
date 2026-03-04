import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class ConfirmEvent extends HookConsumerWidget {
  const ConfirmEvent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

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
                icon: Icon(Icons.send_outlined), 
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  ref.read(eventCreationPageProvider.notifier)
                     .goTo(EventDrawerPage.confirmation);
                },
              )
            ],
          ),
          SizedBox(height: 16,)
        ],
        
      ),
    );
  }
}