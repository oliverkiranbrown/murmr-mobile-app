part of 'matrix_service.dart';

// Opening the SDK's SQLite database and its on-disk media cache. Split out
// because it is setup, not service behaviour: nothing here reads the client.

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
