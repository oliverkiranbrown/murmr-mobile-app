import 'package:flutter/material.dart';
import 'package:hudl_mobile_app/utils/mxc_to_http.dart';
import 'package:matrix/matrix_api_lite.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

// Widget buildAvatar(UserProfile user) {
  
//   print(user.displayname);
//   print(user.avatarUrl);
//   final avatarUrl = mxcToHttp(user.avatarUrl.toString());

//   return shadcn.Avatar(
//     initials: (user.displayname?.isNotEmpty ?? false)
//       ? user.displayname![0].toUpperCase()
//       : 'N/A',
//     provider: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
//     size: 128,
//     backgroundColor: Colors.grey.shade300,
//   );
// }