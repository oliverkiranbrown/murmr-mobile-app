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

/// Fetches the avatar [FileResponse] for [roomId] by hitting the server
/// directly via `getRoomStateWithKey` (bypasses local cache), so changes made
/// via [Room.setAvatar] are reflected immediately without waiting for sync.
///
/// Returns null if the room has no avatar or the state event is not found.
Future<FileResponse?> fetchRoomAvatarContent(
  Client client,
  String roomId,
) async {
  try {
    final content =
        await client.getRoomStateWithKey(roomId, 'm.room.avatar', '');
    final uri = content['url'] as String?;
    if (uri == null) return null;
    final [serverName, mediaId] = mxcToHttp(uri);
    return client.getContent(serverName, mediaId);
  } catch (_) {
    // M_NOT_FOUND — room has no avatar set.
    return null;
  }
}

/// Fetches a [width]×[height] thumbnail [FileResponse] for [roomId] by
/// hitting the server directly via `getRoomStateWithKey`.
///
/// Returns null if the room has no avatar or the state event is not found.
Future<FileResponse?> fetchRoomAvatarThumbnail(
  Client client,
  String roomId,
  int width,
  int height,
) async {
  try {
    final content =
        await client.getRoomStateWithKey(roomId, 'm.room.avatar', '');
    final uri = content['url'] as String?;
    if (uri == null) return null;
    final [serverName, mediaId] = mxcToHttp(uri);
    return client.getContentThumbnail(serverName, mediaId, width, height);
  } catch (_) {
    // M_NOT_FOUND — room has no avatar set.
    return null;
  }
}
