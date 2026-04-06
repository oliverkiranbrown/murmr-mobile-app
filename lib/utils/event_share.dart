// Toggle this to switch between dev and prod URLs.
enum _Env { dev, prod }

const _kEnv = _Env.dev;

const _kEventBaseUrl = _kEnv == _Env.dev
    ? 'http://localhost:3000/e'
    : 'https://murmr.coop/e';

const _kEventDisplayUrl = _kEnv == _Env.dev
    ? 'localhost:3000/e'
    : 'murmr.coop/e';

/// Returns the public share URL for the event with [roomId].
///
/// **Placeholder implementation** — derives a URL-safe identifier from the
/// Matrix room ID's local part (everything between `!` and the first `:`).
/// For example, `!abc123XYZ:murmr.coop` → `https://murmr.coop/e/abc123XYZ`.
///
/// Replace with a server-generated slug lookup once the website supports it.
///
/// [roomId] — Matrix room ID of the event (e.g. `!abc123:murmr.coop`).
/// Returns a full URL string.
String eventShareUrl(String roomId) {
  final localPart = _roomLocalPart(roomId);
  return '$_kEventBaseUrl/$localPart';
}

/// Returns the short display label shown in the share sheet URL pill.
///
/// [roomId] — Matrix room ID of the event.
/// Returns a string like `murmr.coop/e/abc123`.
String eventShareDisplayUrl(String roomId) {
  final localPart = _roomLocalPart(roomId);
  return '$_kEventDisplayUrl/$localPart';
}

/// Returns the pre-filled share message for an event invite.
///
/// [url] — the event's share URL as returned by [eventShareUrl].
/// [eventTitle] — the event title used to personalise the message; falls back
///   to `'an event'` when empty.
String eventShareMessage(String url, String eventTitle) {
  final name = eventTitle.trim().isEmpty ? 'an event' : eventTitle.trim();
  return "You're invited to $name! $url";
}

/// Extracts the local part from a Matrix room ID.
///
/// `!abc123:murmr.coop` → `abc123`
String _roomLocalPart(String roomId) {
  return roomId.replaceFirst('!', '').split(':').first;
}
