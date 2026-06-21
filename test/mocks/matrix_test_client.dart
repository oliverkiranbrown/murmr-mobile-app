import 'package:matrix/matrix.dart';

/// Default Matrix user ID used as the sender for fixture-generated test
/// events when no sender is specified.
const testCreatorId = '@creator:murmr.coop';

/// Placeholder [DatabaseApi] for [createTestClient].
///
/// Tests built on [RoomBuilder] (see `fake_room.dart`) only call
/// [Room.setState] and read-only getters such as [Room.getState] and
/// [Room.getParticipants], neither of which touch the database. Overriding
/// [noSuchMethod] avoids hand-implementing [DatabaseApi]'s large abstract
/// surface; calling any of its real methods throws [NoSuchMethodError],
/// which is the correct signal that a test has started exercising real
/// persistence and needs a different fixture.
class _UnusedDatabaseApi implements DatabaseApi {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

/// Creates a real [Client] suitable for unit tests.
///
/// Backed by [_UnusedDatabaseApi] so that [Room] and [Client] behave with
/// their real SDK semantics (state resolution, membership filtering)
/// rather than a hand-rolled approximation of that logic.
///
/// [userId] — if provided, sets the client's logged-in user ID via the
/// SDK's own [Client.setUserId] test helper.
///
/// Returns a [Client] with no rooms and no logged-in session beyond
/// [userId]. Add rooms via the [Client.rooms] setter (also a test-only SDK
/// helper) once built with [RoomBuilder].
Client createTestClient({String? userId}) {
  final client = Client('murmr_test_client', database: _UnusedDatabaseApi());
  if (userId != null) {
    client.setUserId(userId);
  }
  return client;
}
