import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/contact_providers.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:flutter/material.dart';

class InviteFriends extends HookConsumerWidget {
  const InviteFriends({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncContacts = ref.watch(contactsProvider);
    final invited = ref.watch(invitedUsersProvider);

    return Container(
      constraints: BoxConstraints.expand(
        height: MediaQuery.sizeOf(context).height,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [

          /// --- Title bar
          AppBar(
            title: Center(child: shadcn.Text('Invite Friends').h4),

            leading: shadcn.IconButton(
              icon: const Icon(Icons.chevron_left),
              variance: shadcn.ButtonStyle.ghost(),
              onPressed: () {
                ref
                    .read(eventCreationPageProvider.notifier)
                    .goTo(EventDrawerPage.inputDetails);
              },
            ),

            actions: [
              shadcn.IconButton(
                icon: const Icon(Icons.chevron_right),
                variance: shadcn.ButtonStyle.ghost(),
                onPressed: () {
                  ref
                      .read(eventCreationPageProvider.notifier)
                      .goTo(EventDrawerPage.confirmation);
                },
              )
            ],
          ),
          SizedBox(height: 16),

          /// --- Contact list
          Expanded(
            child: shadcn.ShadcnUI(
              child: asyncContacts.when(
                data: (contactsList) {

                  final invitedUsers = ref.watch(invitedUsersProvider);
                  final notifier = ref.read(invitedUsersProvider.notifier);
                  
                  return ListView.builder(
                    itemCount: contactsList.length,
                    itemBuilder: (context, index) {
                      final p = contactsList[index];
                      final asyncProfilePhoto =
                          ref.watch(profileThumbnailProvider(p.userId));
                      /// --- Has this user been invited?
                      final isInvited = invitedUsers.any((u) => u.userId == p.userId);
                      
                      return ListTile(
                        leading: asyncProfilePhoto.when(
                          data: (image) {
                            return shadcn.Avatar(
                              initials: p.displayName?.isNotEmpty ?? false
                                  ? p.displayName![0].toUpperCase()
                                  : p.userId[0].toUpperCase(),
                              provider: image != null
                                  ? MemoryImage(image.data)
                                  : null,
                              size: 50,
                            );
                          },
                          error: (e, _) => Text('Error $e'),
                          loading: () =>
                              const CircularProgressIndicator(strokeWidth: 2),
                        ),
                        trailing: AnimatedSwitcher(
                          duration: Duration(milliseconds: 200),
                          child: isInvited
                            ? Icon(Icons.check_circle, color: Colors.green,)
                            : Icon(Icons.add_circle_outline)
                        ),
                        title: Text(p.displayName ?? p.userId),
                        subtitle: Text(p.userId),
                        onTap: () {
                          notifier.toggle(p);
                        },
                      );
                    },
                  );
                },
                error: (e, _) => Center(child: Text('Error $e')),
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
          SizedBox(height: 24,),

          /// --- Invite Tray at bottom ---
          Container(
            height: 80,
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: invited.length,
              itemBuilder: (context, index) {
                final p = invited[index];

                return Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Column(
                    children: [
                      shadcn.Avatar(
                        initials: p.displayName?.isNotEmpty ?? false
                          ? p.displayName![0].toUpperCase()
                          : p.userId[0].toUpperCase(),
                        size: 40,
                      ),
                      SizedBox(height: 4,),
                      Text(
                        p.displayName ?? '',
                        overflow: TextOverflow.ellipsis,
                      )
                    ],
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}