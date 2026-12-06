import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';

/// One row of the search list: either a section header or a profile.
sealed class SearchItem {}

/// A section heading such as "On murmr" or "From your contacts".
final class HeaderItem extends SearchItem {
  HeaderItem(this.label);

  final String label;
}

/// A profile row, flagged when it came from the phone book rather than the
/// Matrix user directory.
final class ProfileItem extends SearchItem {
  ProfileItem(this.profile, {required this.isPhoneOnly});

  final MurmrProfile profile;
  final bool isPhoneOnly;
}

/// Merges Matrix directory hits with phone contacts into one ranked list.
///
/// Matrix results come first under an "On murmr" header; contacts the
/// directory did not already return follow under "From your contacts".
/// Phone-only matches are dropped when the directory already has the same
/// matrix ID or phone number.
///
/// [matrix] — raw user-directory results.
/// [phone] — the device address book.
/// [query] — the debounced query, already lower-cased.
List<SearchItem> buildSearchItems({
  required List<Profile> matrix,
  required List<MurmrProfile> phone,
  required String query,
}) {
  // Matrix directory results converted to MurmrProfile.
  final matrixProfiles = matrix.map(MurmrProfile.fromMatrixProfile).toList();

  // Phone contacts filtered by query (name or number substring match).
  final phoneProfiles = phone.where((p) {
    final name = p.displayName.toLowerCase();
    final phone = p.phoneNumber ?? '';
    return name.contains(query) || phone.contains(query);
  }).toList();

  // Deduplicate phone contacts already present in Matrix results by phone.
  final matrixPhones = matrixProfiles
      .map((p) => p.phoneNumber)
      .whereType<String>()
      .toSet();
  final matrixIds = matrixProfiles
      .map((p) => p.matrixUserId)
      .whereType<String>()
      .toSet();
  final uniquePhone = phoneProfiles.where((p) {
    if (p.matrixUserId != null && matrixIds.contains(p.matrixUserId)) {
      return false;
    }
    if (p.phoneNumber != null && matrixPhones.contains(p.phoneNumber)) {
      return false;
    }
    return true;
  }).toList();

  // Section headers: "On murmr" and "From your contacts".
  final items = <SearchItem>[];
  if (matrixProfiles.isNotEmpty) {
    items.add(HeaderItem('On murmr'));
    for (final p in matrixProfiles) {
      items.add(ProfileItem(p, isPhoneOnly: false));
    }
  }
  if (uniquePhone.isNotEmpty) {
    items.add(HeaderItem('From your contacts'));
    for (final p in uniquePhone) {
      items.add(ProfileItem(p, isPhoneOnly: true));
    }
  }

  return items;
}
