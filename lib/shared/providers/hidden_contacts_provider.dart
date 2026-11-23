import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';

const _kAccountDataType = 'coop.murmr.hidden_contacts';

/// Persists a set of hidden contact selection-keys in Matrix account data.
///
/// Returns the complete [Set<String>] of keys for contacts that have been
/// hidden by the user. Use [hide] to add a contact to the set. Data is stored
/// under the account-data type `coop.murmr.hidden_contacts` so it persists
/// across sessions and syncs to other devices.
final hiddenContactsProvider =
    AsyncNotifierProvider<HiddenContactsNotifier, Set<String>>(
      HiddenContactsNotifier.new,
    );

/// Notifier for [hiddenContactsProvider].
///
/// Reads hidden contact keys from Matrix account data and exposes [hide] to
/// add contacts to the set.
class HiddenContactsNotifier extends AsyncNotifier<Set<String>> {
  /// Reads the hidden contact keys from Matrix account data.
  ///
  /// Watches [matrixSyncProvider] so the set refreshes whenever account data
  /// changes (e.g. from another device). Returns an empty set if no hidden
  /// contacts have been stored yet.
  @override
  Future<Set<String>> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final content = matrix.client.accountData[_kAccountDataType]?.content;
    if (content == null) return {};
    final keys = content['keys'];
    if (keys is! List) return {};
    return keys.whereType<String>().toSet();
  }

  /// Adds [key] to the hidden set and persists it to Matrix account data.
  ///
  /// [key] is the [MurmrProfile.selectionKey] for the contact to hide. After
  /// this call, [contactsProvider] will exclude that contact from its list.
  /// Eagerly updates local state so the UI reacts before the next Matrix sync.
  ///
  /// Throws [MatrixException] if the server rejects the account-data write.
  Future<void> hide(String key) async {
    final current = state.value ?? {};
    final updated = {...current, key};
    final matrix = await ref.read(matrixServiceProvider.future);
    await matrix.client.setAccountData(
      matrix.client.userID!,
      _kAccountDataType,
      {'keys': updated.toList()},
    );
    state = AsyncData(updated);
  }
}
