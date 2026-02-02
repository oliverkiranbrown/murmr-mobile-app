import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hooks_riverpod/legacy.dart';
import 'package:hudl_mobile_app/providers/auth_provider.dart';
import 'package:hudl_mobile_app/utils/mxc_to_http.dart';
import 'package:matrix/matrix.dart';
import 'package:matrix/matrix_api_lite/generated/fixed_model.dart';
import '../matrix/matrix_service.dart';
import 'package:image_picker/image_picker.dart';

/// Provide a single instance of MatrixService
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});

/// Grab user display name
final userDisplayNameProvider = 
  AsyncNotifierProvider<UserDisplayNameNotifier, String?>(UserDisplayNameNotifier.new);

class UserDisplayNameNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {

    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = ref.read(userIdProvider);

    if (userId == null) {
      throw StateError('User ID not found');
    }

    /// Following: https://spec.matrix.org/v1.17/client-server-api/#get_matrixclientv3profileuseridkeyname
    final displayname = await matrix.client.getProfileField(userId, 'displayname');

    return Map.fromEntries(displayname.entries)['displayname'] as String?;
  }

  /// Method to update display name (accessed in settings UI)
  Future<void> set(String? displayname) async {

    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = ref.read(userIdProvider);

    if (userId == null) {
      state = AsyncError(StateError('No user id'), StackTrace.current);
      return;
    }

    await matrix.client.setProfileField(
      userId, 
      'displayname',
      {
        'displayname': displayname
      }
    );

    state = AsyncData(displayname);
  }
}

/// Method 
final userProfilePhotoProvider =
  AsyncNotifierProvider<UserProfilePhotoNotifier, FileResponse?>(UserProfilePhotoNotifier.new);

class UserProfilePhotoNotifier extends AsyncNotifier<FileResponse?> {
  @override
  FutureOr<FileResponse?> build() async {
    
    final matrix = await ref.read(matrixServiceProvider.future);
    final userId = ref.read(userIdProvider);

    if (userId == null) {
      throw StateError('User ID not found');
    }

    /// Following: https://spec.matrix.org/v1.17/client-server-api/#get_matrixclientv3profileuseridkeyname 
    final avatarUrl = await matrix.client.getProfileField(
      userId, 'avatar_url'
    );

    /// Unpack Map<String, Object?> structure
    final uri = Map.fromEntries(avatarUrl.entries)['avatar_url'] as String?;

    if (uri == null) {
      return null;
    }

    /// grab media id from uri
    final [serverName, mediaId] = mxcToHttp(uri);

    /// Get the FileResponse from the API to view the result
    final fileResponse = await matrix.client.getContent(serverName, mediaId);
    
    return fileResponse;
  }

  /// Method to update the profile photo (accessed in settings UI)
  Future<void> set(XFile image) async {

    final bytes = await image.readAsBytes();

    final matrixFile = MatrixFile(
      bytes: bytes, 
      name: image.name
    );

    final matrix = await ref.read(matrixServiceProvider.future);

    await matrix.client.setAvatar(matrixFile);

    state = AsyncData(FileResponse(
      contentType: image.mimeType,
      data: bytes
    )); 
  }
}


/// Ability to search through user directory
/// 
/// Following Riverpod's example
/// https://riverpod.dev/docs/concepts2/family 
final directorySearchProvider = 
  AsyncNotifierProvider.autoDispose.family<
    DirectorySearchNotifier,
    List<Profile>,
    String
  >(DirectorySearchNotifier.new,);
class DirectorySearchNotifier extends AsyncNotifier<List<Profile>> {
  // Initalise the query values to use
  DirectorySearchNotifier(this.query);
  final String query;

  @override
  Future<List<Profile>> build() async {
    if (query.isEmpty) return [];

    final matrix = await ref.read(matrixServiceProvider.future);

    final result = await matrix.client.searchUserDirectory(
      query,
      limit: 20
    );

    return result.results;
  }
}

// Small provider to store the query used to search the user directory
final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);

class SearchQueryNotifier extends Notifier<String> {
  @override
  // There's always a string value, not null, just ''.
  String build() => '';

  void set(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

// provider to store the state of the search results
final searchQueryResultsProvider = NotifierProvider<SearchQueryResultsNotifier, List<Profile>>(SearchQueryResultsNotifier.new);

class SearchQueryResultsNotifier extends Notifier<List<Profile>> {
  @override
  List<Profile> build() => [];

  void set(List<Profile> list) {
    state = list;
  }
}

