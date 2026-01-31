// Need to convert matrix content files to http

/// Split
/// 
/// Example
/// 
/// mxc://murmr.localhost/qWDaHbkGcBXoxYHftNQpJCrD
String mxcToHttp(
  String? mxcUrl, 
  {
    String baseUrl = 'http://murmr.localhost',
    String? filename
  }
) {
  if (mxcUrl == null || !mxcUrl.startsWith('mxc://')) return '';

  final parts = mxcUrl.substring(6).split('/'); // remove "mxc://"
  if (parts.length != 2) return '';

  final server = parts[0];
  final mediaId = parts[1];

  var url = '$baseUrl/_matrix/client/v1/media/download/$server/$mediaId';
  if (filename != null && filename.isNotEmpty) {
    url += '/$filename';
  }
  return url;
}