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
    print('past client?');

    //_client.homeserver = Uri.parse('http://murmr.localhost').stripTrailingSlash();

    
    
    /// Check the homeserver. Needed for [login]
    final (wellKnown, versions, loginFlows, authMetadata) = await _client.checkHomeserver(
      Uri.parse('http://murmr.localhost').stripTrailingSlash(),
      fetchAuthMetadata: true
    );

    print(wellKnown);
    print(versions);
    print(loginFlows);
    print(authMetadata);

    /// Connect to the homeserver!
    /// TODO: Add support for alternative homeservers (so you can have full control of your own data)
    //_client.homeserver = Uri.parse('http://murmr.localhost').stripTrailingSlash();

  }

  /// User registration 
  /// 
  /// Want an easy and quick signup process
  Future<void> register({
    required String username,
    required String password,
  }) async {

    print(username);
    print(password);

    try {
      final res = await _client.register(
        username: username,
        password: password,
        initialDeviceDisplayName: 'Initial Device Display Name',
        /// TODO: Add auth to the payload
        // auth: AuthenticationData(
        //   type: 'm.login.registration_token',
        //   session: 
        // )
      );
      print(res.toString());
    } catch (e) {
      print('Error $e');
    }



  }

  /// Log the user in with password auth
  /// 
  /// TODO: Add better auth after properly understanding account persistance in matrix
  Future<void> login({
    required String username,
    required String password,
  }) async {

    final res = await _client.login(
      LoginType.mLoginPassword,
      identifier: AuthenticationUserIdentifier(user: username),
      password: password
    );

    // Set internally but will set explicly for debugging
    //_client.getUser = response.userId;
    print(res.userId);
  }

  Future<void> startSync() async {
    await _client.sync();
  }

  //final BasicEventWithSender eventWithSender = BasicEventWithSender(type: type, content: content, senderId: senderId);





}