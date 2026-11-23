// Boot smoke tests for [MyApp].
//
// These replace the old stock Flutter counter test, which referenced widgets
// that never existed in this app and could therefore never pass. They assert
// only the two startup branches driven by [matrixServiceProvider], so they
// need no plugins, no network and no Matrix client instance.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_service.dart';
import 'package:murmr_mobile_app/main.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets('shows the loading screen while the Matrix client initialises', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // A future that never completes keeps the app on its loading branch.
          matrixServiceProvider.overrideWith(
            (ref) => Completer<MatrixService>().future,
          ),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('Initialisation Error'), findsNothing);
  });

  testWidgets('shows the error screen when the Matrix client fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          matrixServiceProvider.overrideWith(
            (ref) async => throw StateError('boom'),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Initialisation Error'), findsOneWidget);
  });
}
