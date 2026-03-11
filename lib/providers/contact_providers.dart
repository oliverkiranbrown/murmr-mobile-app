

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/providers/friendship_provider.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'dart:async';
import 'package:matrix/matrix.dart';

final contactsProvider = AsyncNotifierProvider.autoDispose<ContactsNotifier, List<Profile>>(ContactsNotifier.new);
class ContactsNotifier extends AsyncNotifier<List<Profile>> {
  @override
  FutureOr<List<Profile>> build() async {
    
    /// TODO: Implement a unified contacts model
    /// Take from the following sources
    /// 1. Phone numbers from mobile contacts
    /// 2. WhatsApp / Instagram Bridges
    /// 3. Matrix contacts
    /// 
    /// For now, will only implement 3
    final List<Profile> totalContacts = [];

    /// Find matrix contacts 
    final matrixMates = await _loadMatrixMates();
    
    totalContacts.addAll(matrixMates);
    
    return totalContacts;
  }

  Future<List<Profile>> _loadMatrixMates() async {
  
    /// Grab rooms from cache
    ref.watch(matrixRoomStateProvider.future);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    final List<Profile> matrixMates = [];

    /// Loop through and find friends
    for (final room in rooms) {

      final create = room.getState("m.room.create");

      final type = create?.content["type"];

      if (type != "coop.murmr.relationship") {
        continue;
      }

      final members = room.getParticipants();
      print("Relationship room ${room.id} has ${members.length} participants");

      /// Check for just one-on-one mates
      /// TODO: Could extend this to view friends of friends?
      /// Would need permissions from settings
      if (members.length != 2) continue;

      /// TODO: implement more cleanly!
      final other = members.firstWhere(
        (m) => m.id != matrix.client.userID
      );

      /// TOOD: clean up
      final user = members.firstWhere(
        (m) => m.id == matrix.client.userID
      );

      if (
        other.membership == Membership.join &&
        user.membership == Membership.join
      ) {
        matrixMates.add(
          Profile(
            avatarUrl: other.avatarUrl,
            displayName: other.displayName,
            userId: other.id
          )
        );
      }
    }

    
    return matrixMates;

  }

}



// /// Provider for contacts
// /// 
// /// Norte
// final contactsProvider = AsyncNotifierProvider<ContactNotifier, List<Contact>>(ContactNotifier.new);
// class ContactNotifier extends AsyncNotifier<List<Contact>> {
//   @override
//   Future<List<Contact>> build() async {
//     return _loadContacts();
//   }
// }

// /// Load contacts from phone using flutter_contacts
// Future<List<Contact>> _loadContacts() async {
//   /// Graceful handling to try avoid app crash
//   try {
//     final permission = await FlutterContacts.requestPermission();

//     if (!permission) {
//       throw Exception('Contact Permission Denied');
//     }

//     return await FlutterContacts.getContacts();
//   } catch (_) {
//     return [];
//   }
  

// }
