import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart'; // local storage (cache)

class MatrixService {
  // create this once, never replace
  late final Client _client;
  // Define a public getter for the client.
  Client get client => _client;

  // ── Account management metadata cache ──────────────────────────────────────
  // Mirrors the Rust SDK's 24-hour volatile cache used by Element X iOS/Android.
  // Populated by warmAccountManagementCache() after login, then re-used on
  // every call to getAccountManagementUrl() until the TTL expires.
  Map<String, dynamic>? _accountManagementMeta;
  DateTime? _metaFetchedAt;
  static const Duration _metaCacheDuration = Duration(hours: 24);

  /// Expose the sync stream
  //late final Stream<SyncUpdate> _client.onSync.stream;
  Stream<SyncUpdate> get onSync => _client.onSync.stream;

  /// Initialises the Matrix client and restores any stored session.
  ///
  /// Creates the SQLite-backed SDK database, constructs the [Client],
  /// registers the sync listener, then calls [Client.init] to load any
  /// previously stored session from the local database. If the user is
  /// already logged in, [Client.init] starts background sync automatically.
  ///
  /// Does NOT call [_prepareHomeserver] here. The homeserver URI is
  /// persisted by the SDK after the first login and restored by [Client.init],
  /// so returning users never need a network round-trip at startup.
  /// For new users, [_prepareHomeserver] is called from [loginWithOIDC] only.
  ///
  /// Throws if the database cannot be opened or [Client.init] fails.
  Future<void> init() async {
    final database = await _createMatrixDatabase();
    _client = Client(
      'murmr_ess',
      database: database,
      importantStateEvents: {eventRoomType, relationshipRoomType},
      // Delegate token refresh to the SDK's sync-lifecycle hook.
      // Called proactively before each /sync (within 1 min of expiry)
      // and reactively on M_UNKNOWN_TOKEN with soft_logout: true.
      // If this throws (e.g. refresh token expired), the SDK calls
      // client.logout() and the user must sign in again.
      onSoftLogout: (client) => client.refreshAccessToken(),
    );

    // Register before client.init() so no early sync events are missed.
    _listenToSync();

    // Restore any stored session from the local database. waitForFirstSync: false
    // means this returns as soon as local state is loaded — network sync runs
    // in the background, keeping startup fast and offline-resilient.
    await _client.init(waitForFirstSync: false);
  }

  /// Utility to open local cache for local storage
  ///
  /// Note: this is required for the matrix-dart-sdk client initalisation.
  Future<Database> _openDatabase() async {
    // Find the location of file storage on the machine
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'murmr_matrix.db');
    return openDatabase(path);
  }

  /// Wrapper to convert db into a MatrixSdkDatabase
  ///
  /// Also enables the SDK's built-in disk file cache (media bytes such as
  /// avatars), stored under the app's support directory. Without
  /// [fileStorageLocation] set, [Client.database].getFile/storeFile are
  /// no-ops and every avatar/media fetch hits the server.
  Future<MatrixSdkDatabase> _createMatrixDatabase() async {
    final sqliteDb = await _openDatabase();
    final supportDir = await getApplicationSupportDirectory();
    final mediaDir = Directory(join(supportDir.path, 'matrix_media'));
    await mediaDir.create(recursive: true);
    return MatrixSdkDatabase.init(
      'murmr_matrix_db',
      database: sqliteDb,
      fileStorageLocation: mediaDir.uri,
      deleteFilesAfterDuration: const Duration(days: 30),
      maxFileSize: 5 * 1024 * 1024,
    );
  }

  /// Discovers the homeserver and fetches OIDC auth metadata.
  ///
  /// Wraps [Client.checkHomeserver] with a 15-second timeout so a slow or
  /// unreachable server cannot stall the app indefinitely. Only called from
  /// [loginWithOIDC] — never from [init].
  ///
  /// Throws [TimeoutException] if the homeserver does not respond within 15 s.
  /// Throws [MatrixException] if the server rejects the request.
  Future<void> _prepareHomeserver() async {
    await _client
        .checkHomeserver(
          Uri.parse('https://murmr.coop').stripTrailingSlash(),
          fetchAuthMetadata: true,
        )
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw TimeoutException(
            'Cannot reach murmr.coop — check your internet connection and try again.',
          ),
        );
  }

  /// Defers login / account registration to MAS via OIDC.
  ///
  /// Calls [_prepareHomeserver] (with a 15-second timeout) to discover the
  /// homeserver and fetch auth metadata, then opens the OIDC flow in the
  /// system browser via [FlutterWebAuth2]. On successful callback, exchanges
  /// the authorisation code for tokens and logs the client in.
  ///
  /// [register] — when true, passes `prompt=create` to MAS so the browser
  /// lands on the registration page instead of the sign-in page.
  ///
  /// Throws [TimeoutException] if the homeserver is unreachable within 15 s.
  /// Throws [Exception] if the OIDC callback contains an error or is missing
  /// required parameters.
  Future<void> loginWithOIDC({bool register = false}) async {
    await _prepareHomeserver();

    const clientUri = 'https://murmr.coop';
    const redirectUri = 'coop.murmr:/auth';

    /// Following docs, let's fetch the auth metadata from homeserver
    final oidcClientData = await _client.registerOidcClient(
      redirectUris: [Uri.parse(redirectUri)],
      //redirectUris: [Uri.parse('murmr://auth')],
      applicationType: OidcApplicationType.native,
      clientInformation: OidcClientInformation(
        clientName: 'murmr',

        /// TODO: fill this out with proper info
        clientUri: Uri.parse(clientUri),
        logoUri: Uri.parse(clientUri),
        tosUri: Uri.parse(clientUri),
        policyUri: Uri.parse(clientUri),
      ),
    );

    /// 3. Create a new OIDC login session
    final session = await _client.initOidcLoginSession(
      oidcClientData: oidcClientData,
      redirectUri: Uri.parse(redirectUri),
      prompt: register ? 'create' : null,
      //redirectUri: Uri.parse('murmr://auth')
    );

    /// 4. Open browser in UI, redirect to homeserver and get code returned
    final returnUrlString = await FlutterWebAuth2.authenticate(
      url: session.authenticationUri.toString(),

      /// Must match the scheme of redirectUri exactly — MAS v1.17.0+ enforces
      /// strict redirect URI matching and returns code as query params (RFC 6749).
      callbackUrlScheme: 'coop.murmr',
    );

    final returnUrl = Uri.parse(returnUrlString);

    // MAS v1.17.0+ returns code and state as query parameters per OAuth 2.0 spec.
    final queryParameters = returnUrl.queryParameters;

    final error = queryParameters['error'];
    if (error != null) {
      throw Exception(
        'OIDC error: $error — ${queryParameters['error_description'] ?? 'no description'}',
      );
    }

    final code = queryParameters['code'];
    final state = queryParameters['state'];
    if (code == null || state == null) {
      throw Exception(
        'OIDC callback missing required parameters (code or state).',
      );
    }

    /// Now we have code, can just login
    await _client.oidcLogin(session: session, code: code, state: state);
  }

  /// Called after a successful login to prime the in-memory cache.
  /// Fire-and-forget — never throws.
  Future<void> warmAccountManagementCache() async {
    await _fetchAccountManagementMeta();
  }

  /// Fetches (or returns the cached) auth metadata from the homeserver.
  ///
  /// Uses /_matrix/client/v1/auth_metadata (Matrix spec v1.15 / MSC2965).
  /// The matrix-dart-sdk v6.1.1 does not yet expose accountManagementUri from
  /// its typed GetAuthMetadataResponse (pending PR #2024), so we call the
  /// endpoint directly and parse the fields we need.
  ///
  /// Uses [_client.homeserver] (resolved via .well-known discovery) rather than
  /// a hardcoded URL so this works regardless of the actual homeserver hostname.
  Future<Map<String, dynamic>?> _fetchAccountManagementMeta() async {
    if (_accountManagementMeta != null &&
        _metaFetchedAt != null &&
        DateTime.now().difference(_metaFetchedAt!) < _metaCacheDuration) {
      return _accountManagementMeta;
    }
    try {
      // _client.homeserver is set to the resolved homeserver URI after
      // checkHomeserver() runs (e.g. https://matrix.murmr.coop via
      // .well-known discovery). Never use a hardcoded URL here.
      final homeserver = _client.homeserver;
      if (homeserver == null) return null;
      final uri = homeserver.replace(path: '/_matrix/client/v1/auth_metadata');
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        _accountManagementMeta =
            jsonDecode(response.body) as Map<String, dynamic>;
        _metaFetchedAt = DateTime.now();
        return _accountManagementMeta;
      }
    } catch (_) {
      // Silently fail — server may not support this endpoint yet.
    }
    return null;
  }

  /// Returns the account management URL for the given MSC4191 action, or null
  /// if the server does not advertise it in account_management_actions_supported.
  ///
  /// Pass action = null to get the bare account_management_uri.
  /// Per MSC4191, the action is only appended if the server advertises support.
  Future<String?> getAccountManagementUrl({String? action}) async {
    final meta = await _fetchAccountManagementMeta();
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

  void _listenToSync() {
    _client.onSync.stream.listen((update) async {
      for (final room in _client.rooms) {
        if (!room.participantListComplete &&
            room.membership == Membership.join) {
          await room.requestParticipants(
            [Membership.join, Membership.invite, Membership.knock],
            true,
            true,
          );
        }
      }
    });
  }
}
