import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_states.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('ContactsEmptyState', () {
    testWidgets('explains that there are no contacts yet', (tester) async {
      await tester.pumpWidget(
        _host(ContactsEmptyState(onRefresh: () async {})),
      );

      expect(find.text('No contacts yet'), findsOneWidget);
      expect(find.text('Search for friends to add them'), findsOneWidget);
    });

    testWidgets('pulling down triggers onRefresh', (tester) async {
      var refreshes = 0;
      await tester.pumpWidget(
        _host(
          ContactsEmptyState(
            onRefresh: () async => refreshes++,
          ),
        ),
      );

      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(refreshes, 1);
    });
  });

  group('ContactsErrorState', () {
    testWidgets('reports the failure and invites a retry', (tester) async {
      await tester.pumpWidget(
        _host(ContactsErrorState(onRefresh: () async {})),
      );

      expect(find.text('Could not load contacts'), findsOneWidget);
      expect(find.text('Pull down to try again'), findsOneWidget);
    });

    testWidgets('pulling down triggers onRefresh', (tester) async {
      var refreshes = 0;
      await tester.pumpWidget(
        _host(
          ContactsErrorState(
            onRefresh: () async => refreshes++,
          ),
        ),
      );

      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(refreshes, 1);
    });
  });
}
