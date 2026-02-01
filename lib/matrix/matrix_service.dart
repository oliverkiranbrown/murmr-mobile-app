import 'package:matrix/matrix.dart';
import 'package:sqflite/sqflite.dart'; // local storage (cache)
import 'package:path/path.dart';
import 'package:matrix/matrix_api_lite/generated/api.dart';

class MatrixService {
  // private variable, assigned once, initalise later
  late final Client _client;
  // Define a public getter for the client.
  Client get client => _client;

  // Define the same for the API
  late final Api _api;
  // Define public getter
  Api get api => _api;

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

  

  Future<void> setDisplayName({
    required String displayname
  }) async {

    //await _client.api

  }

}