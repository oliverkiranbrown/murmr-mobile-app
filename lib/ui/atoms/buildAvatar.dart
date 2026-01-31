import 'package:flutter/material.dart';
import 'package:hudl_mobile_app/utils/mxc_to_http.dart';
import 'package:matrix/matrix_api_lite.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

Widget buildAvatar(String displayname, String avatarUrl) {

  return shadcn.Avatar(
    initials: (displayname?.isNotEmpty ?? false)
      ? displayname![0].toUpperCase()
      : 'N/A',
    provider: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
    size: 128,
    backgroundColor: Colors.grey.shade300,
  );
}