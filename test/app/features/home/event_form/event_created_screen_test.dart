import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/home/event_form/event_created_screen.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Notifier stub that seeds [externalInviteDataProvider] with [_data] on build,
/// so [EventCreatedScreen] renders without a Matrix client or a live drawer.
class _StubExternalInviteData extends ExternalInviteDataNotifier {
  _StubExternalInviteData(this._data);

  final ExternalInviteData? _data;

  @override
  ExternalInviteData? build() => _data;
}

/// Builds a single-identity [MurmrProfile] named [name].
///
/// [matrixUserId] — when non-null the profile is a Murmr (Matrix) invitee;
///   otherwise it is a phone-only contact who still needs an external invite.
MurmrProfile _profile({required String name, String? matrixUserId}) {
  return MurmrProfile(
    identities: [
      MurmrIdentity(
        source: matrixUserId != null
            ? MurmrIdentitySource.matrix
            : MurmrIdentitySource.phone,
        displayName: name,
        matrixUserId: matrixUserId,
        phoneNumber: matrixUserId == null ? '+447000000000' : null,
        rsvpStatus: RsvpStatus.pending,
      ),
    ],
  );
}

/// Pumps [EventCreatedScreen] with [data] seeded into the drawer provider.
Future<void> _pump(WidgetTester tester, ExternalInviteData data) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        externalInviteDataProvider.overrideWith(
          () => _StubExternalInviteData(data),
        ),
      ],
      child: const ShadcnApp(home: Scaffold(child: EventCreatedScreen())),
    ),
  );
}

void main() {
  testWidgets('shows the created headline and splits invitees by Murmr status', (
    tester,
  ) async {
    await _pump(
      tester,
      ExternalInviteData(
        roomId: '!room:test',
        eventTitle: 'Rooftop BBQ',
        invitees: [
          _profile(name: 'Alice Matrix', matrixUserId: '@alice:test'),
          _profile(name: 'Bob No Murmr'),
        ],
      ),
    );

    // Big confirmation headline + event title.
    expect(find.text('Event Created!'), findsOneWidget);
    expect(find.text('Rooftop BBQ'), findsOneWidget);

    // Who has / hasn't been invited, clearly separated (issues #71 and #69).
    expect(find.text('INVITED ON MURMR (1)'), findsOneWidget);
    expect(find.text('NOT ON MURMR YET (1)'), findsOneWidget);
    expect(find.text('Alice Matrix'), findsOneWidget);
    expect(find.text('Bob No Murmr'), findsOneWidget);
  });

  testWidgets('has no back navigation affordance', (tester) async {
    await _pump(
      tester,
      const ExternalInviteData(
        roomId: '!room:test',
        eventTitle: 'Dinner',
        invitees: [],
      ),
    );

    // The page confirms success and offers no way back to the wiped draft.
    expect(find.text('Event Created!'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);

    // Empty states for both sections.
    expect(find.text('No one yet'), findsOneWidget);
    expect(find.text("Everyone's been invited on Murmr 🎉"), findsOneWidget);
  });
}
