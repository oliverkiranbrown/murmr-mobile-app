import 'package:matrix/matrix.dart';
import 'package:sqflite/sqflite.dart'; // local storage (cache)
import 'package:path/path.dart';

class MatrixService {
  // private variable, assigned once, initalise later
  late final Client _client;
  // Define a public getter for the client.
  Client get client => _client;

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
    
    /// Check the homeserver. Needed for [login]
    /// TODO: Add support for alternative homeservers (so you can have full control of your own data)
    await _prepareHomeserver();
  
  }

  /// User registration 
  /// 
  /// Want an easy and quick signup process
  // Future<void> register({
  //   required String username,
  //   required String password,
  // }) async {

  //   try {
  //     final res = await _client.register(
  //       username: username,
  //       password: password,
  //       initialDeviceDisplayName: 'Initial Device Display Name',
  //       auth: AuthenticationData(
  //         type: 'm.login.application_service'
  //       )
  //       /// TODO: Add auth to the payload
  //       // auth: AuthenticationData(
  //       //   type: 'm.login.registration_token',
  //       //   session: 
  //       // )
  //     );
  //     print(res.toString());
  //   } catch (e) {
  //     print('Error $e');
  //   }
  // }

  /// Log the user in with password auth
  /// 
  /// TODO: Add better auth after properly understanding account persistance in matrix
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    /// Ensure homeserver context exists
    await _prepareHomeserver();

    final res = await _client.login(
      LoginType.mLoginPassword,
      identifier: AuthenticationUserIdentifier(user: username),
      password: password
    );

    // Set internally but will set explicly for debugging
    //_client.getUser = response.userId;
    return res;
  }

  // Future<void> testingMSC2964({
  //   required String username,
  //   required String password,
  // }) async {

    /// Trying to implement next gen auth as per the docs from the sdk 
    /// https://github.com/famedly/matrix-dart-sdk/blob/main/doc/oidc-login.md
    /// We want to be a next-gen auth native client
    /// See: https://areweoidcyet.com
    
    /// Following the get started docs
    /// https://github.com/famedly/matrix-dart-sdk/blob/main/doc/get-started.md
    // final dbPath = await getDatabasesPath();
    // final path = join(dbPath, 'murmr_matrix.db');
    
    // final client = Client(
    //   'murmr',
    //   database: await MatrixSdkDatabase.init(
    //     'murmr_matrix_db',
    //     database: await openDatabase(path)
    //   )
    // );

    // /// 1. Fetch auth metadata from ESS
    // final (_,_,_,authMetadata) = await client.checkHomeserver(
    //   Uri.https('murmr.localhost')
    // );

    /// 2. Dynamic client registration 
//     final oidcClientData = await client.registerOidcClient(
//       /// TODO: proper URLs setup following
//       /// https://github.com/sandhose/matrix-spec-proposals/blob/msc/sandhose/oauth2-dynamic-registration/proposals/2966-oauth2-dynamic-registration.md#redirect-uri-validation
//       redirectUris: [
//         Uri.parse('http://localhost'),
//       ], 
//       applicationType: OidcApplicationType.native, 
//       clientInformation: OidcClientInformation(
//         clientName: "Murmr Mobile", 
//         clientUri: Uri.https("murmr.localhost"), 
//         logoUri: Uri.https("murmr.localhost"), 
//         tosUri: Uri.https("murmr.localhost"), 
//         policyUri: Uri.https("murmr.localhost"), 
//       )
//     );

//     print(oidcClientData.clientId);
//     print(oidcClientData.clientInformation);

//     final session = await client.initOidcLoginSession(
//         oidcClientData: oidcClientData,
//         redirectUri: Uri.parse('http://localhost'),
//     );
//     print(session.oidcClientData);
  
//   }


//   //final BasicEventWithSender eventWithSender = BasicEventWithSender(type: type, content: content, senderId: senderId)



}