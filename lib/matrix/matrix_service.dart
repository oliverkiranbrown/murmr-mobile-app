import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:matrix/matrix.dart';
import 'package:sqflite/sqflite.dart'; // local storage (cache)
import 'package:path/path.dart';

class MatrixService {
  // create this once, never replace
  late final Client _client;
  // Define a public getter for the client.
  Client get client => _client;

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
      // Store state in memory
      database: database
      // TODO: add encryption later...
    );
    
    /// Debug logging
    print("CLIENT INSTANCE: ${_client.hashCode}");
    _client.onSyncStatus.stream.listen((status) {
      //print('SYNC STATUS ${status.status}');
    });
    
    /// Check the homeserver. Needed for [login]
    /// TODO: Add support for alternative homeservers (so you can have full control of your own data)
    await _prepareHomeserver();

    // start streaming the state of rooms and updating local cache
    /// TODO: NOTE This starts erroring if the user is not logged in yet
    _listenToSync();
  }

  // can't despose client
  // Future<void> disposeClient() async {
  //   if (_client != null) {
  //     if (_client!.isLogged()) {
  //       await _client!.logout();
  //     }
  //     await _client!.clearCache();
  //     _client = null;
  //   }
  // }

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
    return MatrixSdkDatabase.init(
      'murmr_matrix_db',
      database: sqliteDb
    );
  }

  /// Check homeserver
  Future<void> _prepareHomeserver() async {
    await _client.checkHomeserver(
      Uri.parse('http://murmr.localhost').stripTrailingSlash(),
      fetchAuthMetadata: true
    );
  }

  /// Defer login / account registration to MAS
  Future<void> loginWithOIDC({bool register = false}) async {
    
    // Could use in-built function here
    await _prepareHomeserver();

    final (_,_,_,_) = await _client.checkHomeserver(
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
        policyUri: Uri.parse(clientUri)
      )
    );

    /// 3. Create a new OIDC login session
    final session = await _client.initOidcLoginSession(
      oidcClientData: oidcClientData, 
      redirectUri: Uri.parse(redirectUri),
      prompt: register ? 'create' : null
      //redirectUri: Uri.parse('murmr://auth')
    );

    /// 4. Open browser in UI, redirect to homeserver and get code returned
    final returnUrlString = await FlutterWebAuth2.authenticate(
      url: session.authenticationUri.toString(), 
      /// Which page to direct to on success?
      callbackUrlScheme: "murmr"
    );

    final returnUrl = Uri.parse(returnUrlString);

    final queryParameters = returnUrl.hasFragment
      ? Uri.parse(returnUrl.fragment).queryParameters
      : returnUrl.queryParameters;

    final code = queryParameters['code'] as String;
    final state = queryParameters['state'] as String;

    /// Now we have code, can just login 
    await _client.oidcLogin(
      session: session, 
      code: code, 
      state: state
    );

    // start streaming the state of rooms and updating local cache
    /// TODO: NOTE This starts erroring if the user is not logged in yet
    //_listenToSync();

    // Sync auto-started
    //startTokenRefreshLoop();
  }



  // void startTokenRefreshLoop() async {
  //   final expires = _client.accessTokenExpiresAt;
  //   if (expires == null) return;

  //   final refreshIn = expires.subtract(const Duration(minutes: 1))
  //       .difference(DateTime.now());

  //   if (_client.isLogged()) {
  //     await Future.delayed(refreshIn, () async {
  //       await _client.refreshAccessToken();
  //       startTokenRefreshLoop();
  //     });
  //   }
  // }

  void _listenToSync() {

    _client.onSync.stream.listen((update) async {

      print("SYNC UPDATE: ${update.rooms?.join?.length ?? 0} joined rooms, ${update.rooms?.invite?.length ?? 0} invites, total client rooms: ${_client.rooms.length}");

      for (final room in _client.rooms) {

        print("Room ${room.id} Participant List Complete: ${room.participantListComplete}, membership: ${room.membership}");

        if (!room.participantListComplete && room.membership == Membership.join) {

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
          print("⚠ Skipping participant request for ${room.id}: membership=${room.membership}");
        }
      }
    });
    
    // /// Store data in cache to be read by UI
    // _client.onRoomState.stream.listen((event) async {
    //   final roomId = event.roomId;
    //   final room = _client.getRoomById(roomId);
    //   print(roomId);
    //   if (room == null) return;

    //   try {
    //     print('trying tis');
    //     await room.requestParticipants(
    //       const [
    //         Membership.join,
    //         Membership.invite,
    //         Membership.knock,
    //       ],
    //       false,
    //       true,
    //     );

    //     print("Hydrated members for $roomId");
    //   } catch (e) {
    //     print("Member hydration failed for $roomId: $e");
    //   }
    // });
  }
}