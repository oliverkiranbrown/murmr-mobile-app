// Need to convert matrix content files to http

import 'dart:io';

import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';

/// Split
/// 
/// Example
/// 
/// mxc://murmr.localhost/qWDaHbkGcBXoxYHftNQpJCrD
List<String> mxcToHttp(
  String? mxcUrl, 
  {
    String baseUrl = 'http://murmr.localhost',
    String? filename
  }
) {
  if (mxcUrl == null || !mxcUrl.startsWith('mxc://')) {
    throw FileSystemException('Profile Photo not found');
  }

  final parts = mxcUrl.substring(6).split('/'); // remove "mxc://"
  if (parts.length != 2) {
    throw FileSystemException('the url $mxcUrl was not valid');
  };

  final serverName = parts[0];
  final mediaId = parts[1];

  return [serverName, mediaId];
}