import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/providers/auth_provider.dart';

final routerRefreshProvider = Provider<ValueNotifier<int>>((ref) {
  final notifier = ValueNotifier(0);

  ref.listen(authStateProvider, (_, _) {
    notifier.value++;
  });

  return notifier;
});