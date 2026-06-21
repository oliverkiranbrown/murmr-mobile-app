import 'package:matrix/matrix.dart';
import 'matrix_test_client.dart';

/// Fluent builder for a real [Room] populated with state events.
///
/// Built on [createTestClient] so that [Room.getState] and
/// [Room.getParticipants] run the Matrix SDK's own state-resolution and
/// membership-filtering logic rather than a hand-rolled approximation —
/// see `matrix_test_client.dart` for why that distinction matters for tests.
///
/// Each `with*` method injects one state event via [Room.setState] (the
/// SDK's own state-storage API) and returns `this` so calls can be chained.
/// Call [build] once finished to obtain the resulting [Room].
class RoomBuilder {
  RoomBuilder({String id = '!room:murmr.coop', Client? client})
    : room = Room(id: id, client: client ?? createTestClient());

  final Room room;
  int _eventCounter = 0;

  /// Sets the immutable `m.room.create` event, including murmr's custom
  /// `type` field (e.g. `coop.murmr.relationship`, `coop.murmr.event`).
  RoomBuilder withCreationType(String type, {String creator = testCreatorId}) {
    return withStateEvent('m.room.create', '', {
      'creator': creator,
      'type': type,
    }, senderId: creator);
  }

  /// Sets the room's `m.room.name`.
  RoomBuilder withName(String name) =>
      withStateEvent('m.room.name', '', {'name': name});

  /// Sets the room's `m.room.topic`.
  RoomBuilder withTopic(String topic) =>
      withStateEvent('m.room.topic', '', {'topic': topic});

  /// Adds an `m.room.member` event for [userId] with the given [membership].
  RoomBuilder withMember(
    String userId,
    Membership membership, {
    String? displayName,
  }) {
    return withStateEvent('m.room.member', userId, {
      'membership': membership.name,
      if (displayName != null) 'displayname': displayName,
    }, senderId: userId);
  }

  /// Injects an arbitrary state event for the `(type, stateKey)` slot,
  /// matching murmr's custom state-event conventions (see CLAUDE.md).
  RoomBuilder withStateEvent(
    String type,
    String stateKey,
    Map<String, Object?> content, {
    String senderId = testCreatorId,
  }) {
    room.setState(
      Event(
        type: type,
        content: content,
        eventId: '\$test_event_${_eventCounter++}:murmr.coop',
        senderId: senderId,
        originServerTs: DateTime.now(),
        stateKey: stateKey,
        room: room,
      ),
    );
    return this;
  }

  /// Returns the built [Room]. Calling this is optional — `room` is also
  /// accessible directly for tests that prefer the field.
  Room build() => room;
}
