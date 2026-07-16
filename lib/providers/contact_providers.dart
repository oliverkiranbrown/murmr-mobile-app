import 'dart:async';

import 'package:flutter_contacts/flutter_contacts.dart' as phone_contacts;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/providers/hidden_contacts_provider.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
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
    final hidden = await ref.watch(hiddenContactsProvider.future);
    return MurmrProfile.mergeIdentities([
      ...matrixIdentities,
      ...phoneIdentities,
    ]).where((p) => !hidden.contains(p.selectionKey)).toList();
  }

  /// Returns the raw list of phone contacts as [MurmrIdentity] objects,
  /// or an empty list if permission has not been granted.
  ///
  /// Public so that [phoneContactsProvider] can reuse this logic without
  /// constructing a full [ContactsNotifier].
  Future<List<MurmrIdentity>> loadPhoneContactsPublic() =>
      _loadPhoneContacts();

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

  /// Requests read-only phone contact permission and returns one [MurmrIdentity]
  /// per device contact.
  ///
  /// Fetches name and phone number for each contact so they can be merged with
  /// Matrix identities sharing the same phone number.
  ///
  /// Returns an empty list (instead of throwing) if the user denies permission,
  /// so the contacts list degrades gracefully to Matrix-only contacts.
  Future<List<MurmrIdentity>> _loadPhoneContacts() async {
    final status = await phone_contacts.FlutterContacts.permissions.request(
      phone_contacts.PermissionType.read,
    );
    if (status != phone_contacts.PermissionStatus.granted) {
      // Permission denied — fall back to Matrix-only contacts, no crash.
      return [];
    }
    final contacts = await phone_contacts.FlutterContacts.getAll(
      properties: {
        ContactProperty.name,
        ContactProperty.phone,
      },
    );
    return contacts.map(MurmrIdentity.fromPhoneContact).toList();
  }
}

/// Provides the raw device phone contacts as [MurmrProfile] objects.
///
/// Used by the search screen to show phone-only contacts alongside Matrix
/// directory results. Returns an empty list when permission is denied rather
/// than throwing, so callers degrade gracefully.
///
/// Not autoDispose so the list survives navigation within the contacts tab and
/// does not require re-fetching every time the search screen is visited.
final phoneContactsProvider =
    FutureProvider<List<MurmrProfile>>((ref) async {
  final status = await phone_contacts.FlutterContacts.permissions.request(
    phone_contacts.PermissionType.read,
  );
  if (status != phone_contacts.PermissionStatus.granted) {
    return [];
  }
  final contacts = await phone_contacts.FlutterContacts.getAll(
    properties: {ContactProperty.name, ContactProperty.phone},
  );
  final identities = contacts.map(MurmrIdentity.fromPhoneContact).toList();
  return MurmrProfile.mergeIdentities(identities);
});
