import 'dart:async';

import 'package:flutter_contacts/flutter_contacts.dart' as phone_contacts;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/providers/matrix_providers.dart';
import 'package:hudl_mobile_app/utils/murmr_profile.dart';
import 'package:matrix/matrix.dart';
import 'package:flutter_contacts/models/contact/contact_property.dart';

/// Provider that merges Matrix friends, WhatsApp bridge ghosts, and device
/// phone contacts into a unified list of [MurmrProfile] objects.
///
/// WhatsApp ghosts and phone contacts sharing the same number collapse into
/// a single [MurmrProfile] via [MurmrProfile.mergeIdentities].
final contactsProvider =
    AsyncNotifierProvider.autoDispose<ContactsNotifier, List<MurmrProfile>>(
  ContactsNotifier.new,
);

/// Notifier for [contactsProvider].
///
/// Sources identities from confirmed Matrix friendships and the device phone
/// book, then merges them by phone number so WhatsApp bridge ghosts and their
/// matching phone contacts appear as a single entry.
class ContactsNotifier extends AsyncNotifier<List<MurmrProfile>> {
  @override
  FutureOr<List<MurmrProfile>> build() async {
    final matrixIdentities = await _loadMatrixMates();
    final phoneIdentities = await _loadPhoneContacts();
    print('There are ${matrixIdentities.length} Matrix mates and ${phoneIdentities.length} phone contacts');
    for (final m in phoneIdentities) {
      print('Phone contact: ${m.displayName}, ${m.phoneNumber}');
    }
    return MurmrProfile.mergeIdentities([
      ...matrixIdentities,
      ...phoneIdentities,
    ]);
  }

  /// Returns one [MurmrIdentity] per confirmed Matrix friend.
  ///
  /// Scans all rooms for `coop.murmr.relationship` rooms where both the
  /// current user and the other party have [Membership.join] status.
  ///
  /// Throws nothing — rooms that do not match the expected shape are skipped.
  Future<List<MurmrIdentity>> _loadMatrixMates() async {
    //ref.watch(matrixRoomStateProvider.future);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;
    final identities = <MurmrIdentity>[];

    for (final room in rooms) {
      final type = room.getState('m.room.create')?.content['type'];
      if (type != 'coop.murmr.relationship') continue;

      final members = room.getParticipants();
      if (members.length != 2) continue;

      final other = members.firstWhere((m) => m.id != matrix.client.userID);
      final self = members.firstWhere((m) => m.id == matrix.client.userID);

      if (other.membership == Membership.join &&
          self.membership == Membership.join) {
        final identity = MurmrIdentity.fromRoomMember(other);
        if (identity != null) identities.add(identity);
      }
    }

    return identities;
  }

  /// Requests phone contact permission and returns one [MurmrIdentity] per
  /// device contact.
  ///
  /// Fetches with [withProperties: true] so that phone numbers and display
  /// names are fully populated.
  ///
  /// Throws [Exception] if the user denies permission.
  Future<List<MurmrIdentity>> _loadPhoneContacts() async {
    final status = await phone_contacts.FlutterContacts.permissions.request(
      phone_contacts.PermissionType.readWrite,
    );
    if (status != phone_contacts.PermissionStatus.granted) {
      throw Exception('Phone Contacts Permission Denied');
    }
    final contacts = await phone_contacts.FlutterContacts.getAll(
      properties: {
        ContactProperty.name,
        ContactProperty.phone,
      },
      //withProperties: true,
    );
    return contacts.map(MurmrIdentity.fromPhoneContact).toList();
  }
}
