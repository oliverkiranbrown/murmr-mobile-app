import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class InviteFriends extends HookConsumerWidget {
  const InviteFriends({super.key});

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
            title: Center(child: Text('Invite Friends').h4,),
            /// --- Go back to inputting event details
            leading: [
              IconButton(
                icon: Icon(Icons.chevron_left), 
                variance: ButtonStyle.ghost(),
                onPressed: () {
                  ref.read(eventCreationPageProvider.notifier)
                     .goTo(EventDrawerPage.inputDetails);
                },
              )
            ],
            /// --- Switch to confirming the event
            trailing: [
              IconButton(
                icon: Icon(Icons.chevron_right), 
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