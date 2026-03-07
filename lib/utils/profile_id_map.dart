

import 'package:matrix/matrix_api_lite/generated/model.dart';

List<String> profileToIds(List<Profile> profiles) {
  final invitees = <String>[];
    for (final p in profiles) {
      invitees.add(p.userId);
    }
  return invitees;
}

// List<Profile> userIdsToProfileList(List<String> userIds) async {
  
//   final profiles = <Profile>[];
  

//   for (final id in userIds) {
//     profiles.add(Profile(
//       userId: id,
//       displayName: 
//     ));
//   }
// }