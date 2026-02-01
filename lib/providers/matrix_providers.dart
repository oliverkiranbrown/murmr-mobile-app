import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hudl_mobile_app/providers/auth_provider.dart';
import 'package:matrix/matrix_api_lite/generated/model.dart';
import '../matrix/matrix_service.dart';

/// Provide a single instance of MatrixService
final matrixServiceProvider = FutureProvider<MatrixService>((ref) async {
  final service = MatrixService();
  await service.init();
  return service;
});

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

    final displayname = await matrix.client.getProfileField(userId, 'displayname');

    return Map.fromEntries(displayname.entries)['displayname'] as String?;
  }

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

// final userProfileProviderBetter = 
//   AsyncNotifierProvider<userProfileNotifier, Profile>(userProfileNotifier.new);

// class userProfileNotifier extends AsyncNotifier<Profile> {
//   @override
//   Future<Profile> build() async {
//     final userId = ref.watch(userIdProvider);

//     if (userId == null) {
//       throw StateError('User not authenticated');
//     }

//     final matrix = await ref.watch(matrixServiceProvider.future);

//     final profile = matrix.client.getProfileFromUserId(
//       userId,
//       timeout: Duration(seconds: 1)
//     );

//     return profile;
//   }

//   Future<void> updateDisplayName(
//     String displayname
//   ) async {

//     state = const AsyncLoading();

//     try {
      
//       final matrix = await ref.read(matrixServiceProvider.future);
//       final userId = ref.read(userIdProvider);
      
//       if (userId == null) {
//         throw StateError('No user id');
//       }

//     matrix.client.setProfileField(
//       userId, 
//       'displayname',
//       {
//         'displayname': displayname
//       });

//     state = await displayname;

//     }

//   }


// }