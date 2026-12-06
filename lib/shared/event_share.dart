import 'package:flutter_dotenv/flutter_dotenv.dart';

// Toggle this to switch between DEV and PROD URLs.
enum _Env { dev, prod }

// Default to PROD so release builds without a .env file use the live URLs.
final env = dotenv.get('ENVIRONMENT', fallback: 'PROD');

final _kEnv = _Env.values.byName(env.toLowerCase());

final _kEventBaseUrl = _kEnv == _Env.dev
    ? 'http://localhost:3000/e'
    : 'https://murmr.coop/e';

final _kEventDisplayUrl = _kEnv == _Env.dev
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
/// This is the **single** invite copy used for every invitee: it is
/// deliberately not personalised, because organisers work through several
/// concurrent invites and per-person wording makes that hard to keep track of
/// (issue #73).
///
/// [url] — the event's share URL as returned by [eventShareUrl].
/// [eventTitle] — the event title used to name the event in the message;
///   falls back to `'an event'` when empty.
String eventShareMessage(String url, String eventTitle) {
  final name = eventTitle.trim().isEmpty ? 'an event' : eventTitle.trim();
  return 'Come down to $name if you can make it <3 $url';
}

/// Extracts the local part from a Matrix room ID.
///
/// `!abc123:murmr.coop` → `abc123`
String _roomLocalPart(String roomId) {
  return roomId.replaceFirst('!', '').split(':').first;
}
