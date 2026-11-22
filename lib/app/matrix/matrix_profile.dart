import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import 'package:murmr_mobile_app/shared/mxc_to_http.dart';

/// Returns cached bytes for [mxcUri] from the SDK's on-disk file cache
/// ([Client.database].getFile) if present, otherwise downloads via
/// [download] and writes the result to the cache before returning.
///
/// Requires [Client]'s underlying `MatrixSdkDatabase` to have been
/// constructed with a `fileStorageLocation` (see `MatrixService`); otherwise
/// every call falls through to [download].
Future<FileResponse?> _cachedOrDownload(
  Client client,
  Uri? mxcUri,
  Future<FileResponse> Function(String serverName, String mediaId) download,
) async {
  if (mxcUri == null) return null;

  final cached = await client.database.getFile(mxcUri);
  if (cached != null) return FileResponse(data: cached);

  final [serverName, mediaId] = mxcToHttp(mxcUri.toString());
  final response = await download(serverName, mediaId);
  await client.database.storeFile(
    mxcUri,
    response.data,
    DateTime.now().millisecondsSinceEpoch,
  );
  return response;
}

/// Tags [mxcUri] with [width]/[height] query params so a thumbnail and the
/// full-size image for the same avatar don't collide in the file cache —
/// the cache is keyed purely off the URI, which is otherwise identical for
/// both.
Uri _thumbnailCacheKey(Uri mxcUri, int width, int height) => mxcUri.replace(
  queryParameters: {...mxcUri.queryParameters, 'w': '$width', 'h': '$height'},
);

/// Fetches the avatar [FileResponse] for [userId], serving from the local
/// file cache when available.
///
/// The avatar URL itself comes from [Client.getUserProfile], which is a
/// persisted, read-through cache (1-day TTL, invalidated immediately when an
/// `m.room.member` event for [userId] arrives during sync) — so this is
/// fresh enough without hitting the network on every call.
Future<FileResponse?> fetchUserAvatarContent(
  Client client,
  String userId,
) async {
  final profile = await client.getUserProfile(userId);
  final avatarUrl = profile.avatarUrl;
  return _cachedOrDownload(
    client,
    avatarUrl,
    (serverName, mediaId) => client.getContent(serverName, mediaId),
  );
}

/// Fetches a [width]x[height] thumbnail [FileResponse] for [userId], serving
/// from the local file cache when available.
///
/// See [fetchUserAvatarContent] for how the avatar URL is sourced.
Future<FileResponse?> fetchUserAvatarThumbnail(
  Client client,
  String userId,
  int width,
  int height,
) async {
  final profile = await client.getUserProfile(userId);
  final avatarUrl = profile.avatarUrl;
  if (avatarUrl == null) return null;
  return _cachedOrDownload(
    client,
    _thumbnailCacheKey(avatarUrl, width, height),
    (serverName, mediaId) =>
        client.getContentThumbnail(serverName, mediaId, width, height),
  );
}

/// Fetches the avatar [FileResponse] for [room], serving from the local file
/// cache when available.
///
/// [Room.avatar] reads from already-synced local room state, so this never
/// hits the network just to find the avatar URL.
///
/// Returns null if the room has no avatar set.
Future<FileResponse?> fetchRoomAvatarContent(Room room) {
  return _cachedOrDownload(
    room.client,
    room.avatar,
    (serverName, mediaId) => room.client.getContent(serverName, mediaId),
  );
}

/// Fetches a [width]x[height] thumbnail [FileResponse] for [room]'s avatar,
/// serving from the local file cache when available.
///
/// See [fetchRoomAvatarContent] for how the avatar URL is sourced.
///
/// Returns null if the room has no avatar set.
Future<FileResponse?> fetchRoomAvatarThumbnail(
  Room room,
  int width,
  int height,
) {
  final avatarUrl = room.avatar;
  if (avatarUrl == null) return Future.value(null);
  return _cachedOrDownload(
    room.client,
    _thumbnailCacheKey(avatarUrl, width, height),
    (serverName, mediaId) =>
        room.client.getContentThumbnail(serverName, mediaId, width, height),
  );
}
