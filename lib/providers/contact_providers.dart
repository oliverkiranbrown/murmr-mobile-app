import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; 


/// Provider for contacts
/// 
/// Norte
final contactsProvider = AsyncNotifierProvider<ContactNotifier, List<Contact>>(ContactNotifier.new);
class ContactNotifier extends AsyncNotifier<List<Contact>> {
  @override
  Future<List<Contact>> build() async {
    return _loadContacts();
  }
}

/// Load contacts from phone using flutter_contacts
Future<List<Contact>> _loadContacts() async {
  final permission = await FlutterContacts.requestPermission();

  if (!permission) {
    throw Exception('Contact Permission Denied');
  }

  final contacts = await FlutterContacts.getContacts();
  return contacts;

}
