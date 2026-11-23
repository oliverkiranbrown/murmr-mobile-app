import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_location.dart';

/// Stores and retrieves the user's home area using Matrix account data.
///
/// The home area is persisted under the account-data key
/// `coop.murmr.home_location` so it survives across sessions and devices.
/// A `null` value indicates that the user has not set a home area.
final homeLocationProvider =
    AsyncNotifierProvider<HomeLocationNotifier, MurmrLocation?>(
      HomeLocationNotifier.new,
    );

/// Notifier for [homeLocationProvider].
///
/// Reads the current home location from Matrix account data on every sync, and
/// exposes [setHomeLocation] / [clearHomeLocation] to mutate it.
class HomeLocationNotifier extends AsyncNotifier<MurmrLocation?> {
  /// Reads `coop.murmr.home_location` from Matrix account data and returns the
  /// deserialised [MurmrLocation], or `null` if no home area has been set.
  ///
  /// Watches [matrixSyncProvider] so the value refreshes whenever Matrix syncs
  /// (e.g. after another device updates the account data).
  ///
  /// Returns `null` if the account-data key is absent or contains an empty map.
  @override
  Future<MurmrLocation?> build() async {
    // Stay reactive — rebuild whenever Matrix syncs.
    ref.watch(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);

    final content =
        matrix.client.accountData['coop.murmr.home_location']?.content;

    if (content == null || content.isEmpty) return null;

    return MurmrLocation.fromJson(Map<String, Object?>.from(content));
  }

  /// Persists [location] as the user's home area in Matrix account data.
  ///
  /// Writes to `coop.murmr.home_location` via [Client.setAccountData]. The
  /// next sync will cause [build] to re-run and reflect the new value.
  ///
  /// [location] — the area the user wants to set as their home.
  ///
  /// Throws [MatrixException] if the server rejects the account-data write.
  Future<void> setHomeLocation(MurmrLocation location) async {
    final matrix = await ref.read(matrixServiceProvider.future);
    await matrix.client.setAccountData(
      matrix.client.userID!,
      'coop.murmr.home_location',
      location.toJson(),
    );
    // Eagerly update local state so the UI reflects the change before the next
    // sync arrives.
    state = AsyncData(location);
  }

  /// Clears the user's home area by writing an empty map to Matrix account data.
  ///
  /// After this call, [build] will return `null` on the next sync.
  ///
  /// Throws [MatrixException] if the server rejects the account-data write.
  Future<void> clearHomeLocation() async {
    final matrix = await ref.read(matrixServiceProvider.future);
    await matrix.client.setAccountData(
      matrix.client.userID!,
      'coop.murmr.home_location',
      {},
    );
    state = const AsyncData(null);
  }
}
