import 'dart:convert';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;
import 'package:matrix/matrix.dart';
import 'package:sqflite/sqflite.dart'; // local storage (cache)
import 'package:path/path.dart';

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

  /// Initalise the matrix client.
  ///
  /// Prepares the client instance.
  /// No login or sync here.
  Future<void> init() async {
    // Build the local cache
    var database = await _createMatrixDatabase();
    // Create the connection
    _client = Client(
      'murmr_ess',
      database: database,
      importantStateEvents: {"coop.murmr.event"},
      // Delegate token refresh to the SDK's sync-lifecycle hook.
      // Called proactively before each /sync (within 1 min of expiry)
      // and reactively on M_UNKNOWN_TOKEN with soft_logout: true.
      // If this throws (e.g. refresh token expired), the SDK calls
      // client.logout() and the user must sign in again.
      onSoftLogout: (client) => client.refreshAccessToken(),
      // TODO: add encryption later...
    );

    /// Debug logging
    print("CLIENT INSTANCE: ${_client.hashCode}");
    // _client.onSyncStatus.stream.listen((status) {
    //   //print('SYNC STATUS ${status.status}');
    // });

    /// Check the homeserver. Needed for [login]
    /// TODO: Add support for alternative homeservers (so you can have full control of your own data)
    await _prepareHomeserver();

    // start streaming the state of rooms and updating local cache
    /// TODO: NOTE This starts erroring if the user is not logged in yet
    _listenToSync();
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
  Future<MatrixSdkDatabase> _createMatrixDatabase() async {
    final sqliteDb = await _openDatabase();
    return MatrixSdkDatabase.init('murmr_matrix_db', database: sqliteDb);
  }

  /// Check homeserver
  Future<void> _prepareHomeserver() async {
    await _client.checkHomeserver(
      Uri.parse('http://murmr.localhost').stripTrailingSlash(),
      fetchAuthMetadata: true,
    );
  }

  /// Defer login / account registration to MAS
  Future<void> loginWithOIDC({bool register = false}) async {
    // Could use in-built function here
    await _prepareHomeserver();

    final (_, _, _, _) = await _client.checkHomeserver(
      Uri.https('murmr.localhost'),
      fetchAuthMetadata: true,
    );

    const clientUri = 'https://murmr.localhost';
    const redirectUri = 'localhost.murmr:/auth';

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

      /// Which page to direct to on success?
      callbackUrlScheme: "murmr",
    );

    final returnUrl = Uri.parse(returnUrlString);

    final queryParameters = returnUrl.hasFragment
        ? Uri.parse(returnUrl.fragment).queryParameters
        : returnUrl.queryParameters;

    final code = queryParameters['code'] as String;
    final state = queryParameters['state'] as String;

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
      // checkHomeserver() runs (e.g. https://matrix.murmr.localhost via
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
          print("✓ Requesting participants for joined room ${room.id}");

          /// Do you need to be a room member to request participants?
          //if (room.membership != Membership.join) continue;

          await room.requestParticipants(
            [Membership.join, Membership.invite, Membership.knock],
            //false, // stop skipping over warning about trying to access room list
            true,
            true,
          );
        } else if (!room.participantListComplete) {
          print(
            "⚠ Skipping participant request for ${room.id}: membership=${room.membership}",
          );
        }
      }
    });
  }
}
