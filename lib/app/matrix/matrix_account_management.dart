part of 'matrix_service.dart';

// The MSC2965 account-management metadata cache.
//
// Mirrors the Rust SDK's 24-hour volatile cache used by Element X iOS/Android:
// the homeserver's /auth_metadata is fetched once after login and re-used until
// the TTL expires. It lives in its own small object so [MatrixService] can stay
// a thin wrapper over the client.

/// Cached copy of the homeserver's account-management metadata.
///
/// Holds no state the app reasons about — only the last response and when it
/// was fetched, so repeat calls during a session do not re-hit the network.
class _AccountManagementCache {
  Map<String, dynamic>? _meta;
  DateTime? _fetchedAt;
  static const Duration _ttl = Duration(hours: 24);

  /// Primes the cache after a successful login.
  ///
  /// [client] — the logged-in client, used for its resolved homeserver.
  ///
  /// Fire-and-forget: failures are swallowed, since the endpoint is optional.
  Future<void> warm(Client client) => _fetch(client);

  /// Returns the account management URL for [action], or null if the server
  /// does not advertise it.
  ///
  /// [client] — the logged-in client, used for its resolved homeserver.
  /// [action] — MSC4191 action to append, or null for the bare
  ///   `account_management_uri`. Only appended when the server lists it in
  ///   `account_management_actions_supported`.
  ///
  /// Returns null when the metadata is unavailable.
  Future<String?> urlFor(Client client, {String? action}) async {
    final meta = await _fetch(client);
    if (meta == null) return null;

    final baseUri = meta['account_management_uri'] as String?;
    if (baseUri == null) return null;

    if (action == null) return baseUri;

    final supported =
        (meta['account_management_actions_supported'] as List<dynamic>?)
            ?.cast<String>() ??
        [];

    if (!supported.contains(action)) return null;

    return '$baseUri?action=$action';
  }

  /// Fetches (or returns the cached) auth metadata from the homeserver.
  ///
  /// Uses /_matrix/client/v1/auth_metadata (Matrix spec v1.15 / MSC2965).
  /// The matrix-dart-sdk v6.1.1 does not yet expose accountManagementUri from
  /// its typed GetAuthMetadataResponse (pending PR #2024), so we call the
  /// endpoint directly and parse the fields we need.
  ///
  /// Uses [Client.homeserver] (resolved via .well-known discovery) rather than
  /// a hardcoded URL so this works regardless of the actual homeserver hostname.
  Future<Map<String, dynamic>?> _fetch(Client client) async {
    if (_meta != null &&
        _fetchedAt != null &&
        DateTime.now().difference(_fetchedAt!) < _ttl) {
      return _meta;
    }
    try {
      // client.homeserver is set to the resolved homeserver URI after
      // checkHomeserver() runs (e.g. https://matrix.murmr.coop via
      // .well-known discovery). Never use a hardcoded URL here.
      final homeserver = client.homeserver;
      if (homeserver == null) return null;
      final uri = homeserver.replace(path: '/_matrix/client/v1/auth_metadata');
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        _meta = jsonDecode(response.body) as Map<String, dynamic>;
        _fetchedAt = DateTime.now();
        return _meta;
      }
    } catch (_) {
      // Silently fail — server may not support this endpoint yet.
    }
    return null;
  }
}
