import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/group_invite_tile.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/friend_group.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Builds a Matrix-linked [MurmrProfile] named [name].
MurmrProfile _profile(String name, String matrixUserId) {
  return MurmrProfile(
    identities: [
      MurmrIdentity(
        source: MurmrIdentitySource.matrix,
        displayName: name,
        matrixUserId: matrixUserId,
        rsvpStatus: RsvpStatus.pending,
      ),
    ],
  );
}

/// Builds a group named "Weekend Crew" backed by `!group:test`.
FriendGroup _group({List<MurmrProfile> members = const []}) {
  return FriendGroup(
    roomId: '!group:test',
    name: 'Weekend Crew',
    members: members,
  );
}

/// Pumps [tile], stubbing the room avatar so no Matrix client is created.
Future<void> _pump(WidgetTester tester, GroupInviteTile tile) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        roomAvatarProvider(
          '!group:test',
        ).overrideWithBuild((ref, notifier) => null),
      ],
      child: shadcn.ShadcnApp(home: Scaffold(body: tile)),
    ),
  );
}

void main() {
  final alice = _profile('Alice', '@alice:test');
  final bob = _profile('Bob', '@bob:test');

  testWidgets('reveals the members only once the row is expanded', (
    tester,
  ) async {
    await _pump(
      tester,
      GroupInviteTile(
        group: _group(members: [alice, bob]),
        invitedIds: const {},
        onToggle: () {},
      ),
    );

    expect(find.text('2 members'), findsOneWidget);
    expect(find.text('Alice'), findsNothing);
    expect(find.text('Bob'), findsNothing);

    await tester.tap(find.text('Weekend Crew'));
    await tester.pumpAndSettle();

    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);

    // Second tap collapses it again.
    await tester.tap(find.text('Weekend Crew'));
    await tester.pumpAndSettle();

    expect(find.text('Alice'), findsNothing);
    expect(find.text('Bob'), findsNothing);
  });

  testWidgets('ticks members that are already invited', (tester) async {
    await _pump(
      tester,
      GroupInviteTile(
        group: _group(members: [alice, bob]),
        invitedIds: const {'@alice:test'},
        onToggle: () {},
      ),
    );

    // Partial selection: the group itself is not marked as fully invited.
    expect(find.byIcon(Icons.check_circle), findsNothing);
    expect(find.byIcon(Icons.group_add_outlined), findsOneWidget);

    await tester.tap(find.text('Weekend Crew'));
    await tester.pumpAndSettle();

    // Exactly one member tick, for Alice.
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('the trailing icon toggles the group without expanding', (
    tester,
  ) async {
    var toggles = 0;
    await _pump(
      tester,
      GroupInviteTile(
        group: _group(members: [alice, bob]),
        invitedIds: const {},
        onToggle: () => toggles++,
      ),
    );

    await tester.tap(find.byIcon(Icons.group_add_outlined));
    await tester.pumpAndSettle();

    expect(toggles, 1);
    expect(find.text('Alice'), findsNothing);

    // Fully invited → the icon becomes the green check.
    await _pump(
      tester,
      GroupInviteTile(
        group: _group(members: [alice, bob]),
        invitedIds: const {'@alice:test', '@bob:test'},
        onToggle: () {},
      ),
    );

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('shows an empty state for a group with no members', (
    tester,
  ) async {
    await _pump(
      tester,
      GroupInviteTile(
        group: _group(),
        invitedIds: const {},
        onToggle: () {},
      ),
    );

    expect(find.text('0 members'), findsOneWidget);

    await tester.tap(find.text('Weekend Crew'));
    await tester.pumpAndSettle();

    expect(find.text('No members in this group yet'), findsOneWidget);
  });
}
