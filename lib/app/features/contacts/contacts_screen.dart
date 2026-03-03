import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:flutter/material.dart';
import '../../../providers/contact_providers.dart';

/// Screen for contacts page
/// 
/// TODO (shorter-term):
/// - Add a search bar so you can add friends from across the matrix network
/// - Make those new friends appear in the contact UI
/// - Have some difference between the people who are just on your contact list
///   and the people who you've added through the app
/// - Make the search list also include people from the contact list
/// - Create some ability to send a friend request
/// - Store pending contacts on the contacts page
/// 
/// TODO (longer-term): 
/// - Ability to import contacts from phone.
/// - Manupulating and viewing the list of contacts.
/// - Better permissions handling
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncContacts = ref.watch(contactsProvider);

    return Scaffold(
      appBar: AppBar(
        title: SafeArea(
          top: true,
          child: shadcn.Text('Contacts').h4,
        ),
        actions: [
          shadcn.IconButton.link(
            icon: Icon(shadcn.BootstrapIcons.personAdd),
            size: shadcn.ButtonSize(1.2),
            onPressed: () {
              // Open friend requests screen
              GoRouter.of(context).go('/contacts/requests');
            },
          )
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: shadcn.Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  // Open search sheet here
                  GoRouter.of(context).go('/contacts/search');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        shadcn.RadixIcons.magnifyingGlass,
                        size: 18,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Search for contacts',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: shadcn.ShadcnUI(
        // Needs .when to unpack async value.
        //child: Center(child: Text('To implement')),)
        child: asyncContacts.when(
          data: (contactsList) {
            return ListView.builder(
              itemCount: contactsList.length,
              itemBuilder: (context, index) {
                final p = contactsList[index];
                final asyncProfilePhoto = ref.watch(profileThumbnailProvider(p.userId));
                return ListTile(
                  leading: asyncProfilePhoto.when(
                    data: (image) {
                      return shadcn.Avatar(
                        initials: p.displayName?.isNotEmpty ?? false
                          ? p.displayName![0].toUpperCase()
                          : p.userId[0].toUpperCase(),
                          // show avatar if avalible
                        provider: image != null
                          ? MemoryImage(image.data)
                          : null,
                        size: 50,
                      );
                    }, 
                    error: (e, _) => Text('Error $e'), 
                    loading: () => CircularProgressIndicator()
                  ),
                  title: Text(p.displayName ?? p.userId),
                  subtitle: Text(p.userId),
                  onTap: () {
                    // When a user clicks on a profile
                    GoRouter.of(context).go('/contacts/${p.userId}');
                  },
                );
              },
            );
          }, 
          error: (err, stack) => Center(child: Text('Error: $err')), 
          loading: () => const Center(child: CircularProgressIndicator(),)
        )
      )
    );
  }
}

        // child: contacts.when(
        //   data: (contacts) {
        //     return ListView.builder(
        //       itemCount: contacts.length,
        //       itemBuilder: (context, i) {
        //         final contact = contacts[i];
        //         return ListTile(
        //           title: Text(contact.displayName),
        //         );
        //       },
        //     );
        //   }, 
        //   error: (err, stack) => Center(child: Text('Error: $err')), 
        //   loading: () => const Center(child: CircularProgressIndicator(),)
        // ),

