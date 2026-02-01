import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:flutter/material.dart';
import '../../../providers/contract_providers.dart';
import 'package:riverpod/riverpod.dart';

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
    final contacts = ref.watch(contactsProvider);

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Contacts').h4,
      ),
      body: shadcn.ShadcnUI(
        // Needs .when to unpack async value.
        child: contacts.when(
          data: (contacts) {
            return ListView.builder(
              itemCount: contacts.length,
              itemBuilder: (context, i) {
                final contact = contacts[i];
                return ListTile(
                  title: Text(contact.displayName),
                );
              },
            );
          }, 
          error: (err, stack) => Center(child: Text('Error: $err')), 
          loading: () => const Center(child: CircularProgressIndicator(),)
        ),
      ),
    );
  }
    
}

