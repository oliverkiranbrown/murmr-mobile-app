import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/contact_providers.dart';
import 'package:hudl_mobile_app/providers/event_drawer_provider.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:flutter/material.dart';

class InviteFriends extends HookConsumerWidget {
  const InviteFriends({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncContacts = ref.watch(contactsProvider);
    //final invitedUsers = ref.watch(invitedUsersProvider);
    final invitedUsers = ref.watch(eventDraftProvider).invitedUsers;
    //final notifier = ref.read(invitedUsersProvider.notifier);
    final notifier = ref.read(eventDraftProvider.notifier);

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
                          /// --- Switch user in list
                          notifier.toggleInvite(p);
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

          /// --- Divider for visual clarity ---
          SizedBox(height: 24,),
          Divider(),
          SizedBox(height: 16,),

          /// --- List of invitees ---
          Center(child: Text('Invitees').h4.muted,),
          SizedBox(height: 16,),
          Expanded(
            child: shadcn.ShadcnUI(
              child: ListView.builder(
                itemCount: invitedUsers.length,
                itemBuilder: (context, index) {
                  final p = invitedUsers[index];
                  final asyncProfilePhoto =
                    ref.watch(profileThumbnailProvider(p.userId));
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
                      child: Icon(Icons.cancel)
                    ),
                    title: Text(p.displayName ?? p.userId),
                    subtitle: Text(p.userId),
                    onTap: () {
                      notifier.toggleInvite(p);
                    },
                  );
                },
              )
            )
          ),

          /// --- Confirm decision?
          shadcn.ShadcnUI(
            child: shadcn.Card(
              padding: EdgeInsets.all(24),
              child: shadcn.Button(
                enabled: invitedUsers.isNotEmpty,
                style: shadcn.ButtonStyle(
                  variance: shadcn.ButtonVariance.secondary,
                  size: shadcn.ButtonSize.normal
                ),
                onPressed: () {
                  /// --- Take to [InviteFriends] ---
                  ref.read(eventCreationPageProvider.notifier)
                    .goTo(EventDrawerPage.confirmation);
                },
                child: Text(
                  'Confirm selection' 
                ).h4
              ),
            )
          )
        ],
      ),
    );
  }
}