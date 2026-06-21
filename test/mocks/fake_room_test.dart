import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/utils/matrix_room_types.dart';

import 'fake_room.dart';
import 'matrix_test_client.dart';

void main() {
  group('RoomBuilder', () {
    test('withCreationType and withMember round-trip via real Room getters', () {
      final room = RoomBuilder()
          .withCreationType(relationshipRoomType)
          .withMember(testCreatorId, Membership.join)
          .withMember('@friend:murmr.coop', Membership.invite)
          .build();

      expect(
        room.getState('m.room.create')?.content['type'],
        relationshipRoomType,
      );

      final participants = room.getParticipants([
        Membership.join,
        Membership.invite,
      ]);
      expect(participants.map((m) => m.id), containsAll([
        testCreatorId,
        '@friend:murmr.coop',
      ]));
      expect(
        participants.firstWhere((m) => m.id == '@friend:murmr.coop').membership,
        Membership.invite,
      );
    });

    test('withName and withTopic populate room.name and room.topic', () {
      final room = RoomBuilder().withName('Picnic').withTopic('Bring snacks').build();

      expect(room.name, 'Picnic');
      expect(room.topic, 'Bring snacks');
    });

    test('withStateEvent stores a custom (type, stateKey) state event', () {
      final room = RoomBuilder()
          .withStateEvent(eventRoomType, eventDetailsStateEventType, {
            'startTime': '2026-07-01T12:00:00.000Z',
          })
          .build();

      final state = room.getState(eventRoomType, eventDetailsStateEventType);
      expect(state?.content['startTime'], '2026-07-01T12:00:00.000Z');
    });
  });
}
