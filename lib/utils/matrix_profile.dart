import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'mxc_to_http.dart';

/// Fetches the avatar [FileResponse] for [userId] by hitting the server
/// directly via `getProfileField` (bypasses local cache), so changes are
/// reflected immediately.
Future<FileResponse?> fetchAvatarContent(Client client, String userId) async {
  final field = await client.getProfileField(userId, 'avatar_url');
  final uri = Map.fromEntries(field.entries)['avatar_url'] as String?;
  if (uri == null) return null;
  final [serverName, mediaId] = mxcToHttp(uri);
  return client.getContent(serverName, mediaId);
}

/// Fetches a thumbnail [FileResponse] for [userId] at [width]×[height] by
/// hitting the server directly via `getProfileField`.
Future<FileResponse?> fetchAvatarThumbnail(
  Client client,
  String userId,
  int width,
  int height,
) async {
  final field = await client.getProfileField(userId, 'avatar_url');
  final uri = Map.fromEntries(field.entries)['avatar_url'] as String?;
  if (uri == null) return null;
  final [serverName, mediaId] = mxcToHttp(uri);
  return client.getContentThumbnail(serverName, mediaId, width, height);
}

/// Fetches the avatar [FileResponse] for [userId] from the local Matrix cache
/// via `getUserProfile`. Use when immediate freshness is not required.
Future<FileResponse?> fetchCachedAvatarContent(
  Client client,
  String userId,
) async {
  final profile = await client.getUserProfile(userId);
  final avatarUrl = profile.avatarUrl;
  if (avatarUrl == null) return null;
  final [serverName, mediaId] = mxcToHttp(avatarUrl.toString());
  return client.getContent(serverName, mediaId);
}
