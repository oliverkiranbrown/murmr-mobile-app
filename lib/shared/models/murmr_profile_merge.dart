part of 'murmr_profile.dart';

// Grouping the identities collected from a room into one profile per real
// person: identities that share a phone number are the same human.

/// Merges [identities] into one [MurmrProfile] per real person.
///
/// Identities sharing a [MurmrIdentity.phoneNumber] are grouped into a single
/// profile; identities with no phone number each become their own profile,
/// since there is no signal to link them.
List<MurmrProfile> _mergeIdentities(List<MurmrIdentity> identities) {
  final byPhone = <String, List<MurmrIdentity>>{};
  final noPhone = <MurmrIdentity>[];

  for (final identity in identities) {
    final phone = identity.phoneNumber;
    if (phone != null) {
      byPhone.putIfAbsent(phone, () => []).add(identity);
    } else {
      noPhone.add(identity);
    }
  }

  return [
    ...byPhone.values.map((group) => MurmrProfile(identities: group)),
    ...noPhone.map((i) => MurmrProfile(identities: [i])),
  ];
}
