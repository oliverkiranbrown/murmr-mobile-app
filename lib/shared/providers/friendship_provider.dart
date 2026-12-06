import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/user_status.dart';

part 'relationship_actions.dart';

final matrixRoomStateProvider = StreamProvider<void>((ref) async* {
  final matrix = await ref.watch(matrixServiceProvider.future);

  yield* matrix.client.onRoomState.stream;
});

final relationshipProvider = AsyncNotifierProvider.autoDispose
    .family<RelationshipNotifier, FriendshipStatus, String>(
      RelationshipNotifier.new,
    );

class RelationshipNotifier extends AsyncNotifier<FriendshipStatus>
    with RelationshipActions {
  RelationshipNotifier(this.userId);

  @override
  final String userId;

  @override
  FutureOr<FriendshipStatus> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    // Scan relationship rooms with a broader membership filter that includes
    // Membership.leave. The default getParticipants() filter excludes leave,
    // which means we would not detect a room where the other user has already
    // left (orphaned room). Detecting that case lets us:
    //   (a) return noRelationship immediately instead of showing nothing, and
    //   (b) schedule cleanup of the orphaned room so it cannot shadow a future
    //       relationship room if the two users re-connect later.
    const broadFilter = [
      Membership.join,
      Membership.invite,
      Membership.knock,
      Membership.leave,
    ];

    Room? room;
    for (final r in matrix.client.rooms) {
      final type = r.getState('m.room.create')?.content['type'] as String?;
      if (type != relationshipRoomType) continue;

      final members = r.getParticipants(broadFilter);
      if (members.length == 2 && members.any((m) => m.id == userId)) {
        room = r;
        break;
      }
    }

    if (room == null) return FriendshipStatus.noRelationship;

    final members = room.getParticipants(broadFilter);
    final me = members.firstWhere((m) => m.id == matrix.client.userID);
    final other = members.firstWhere((m) => m.id != matrix.client.userID);

    // The other user left — they ended the friendship from their side.
    // Schedule cleanup of this now-orphaned room so it cannot interfere with
    // a future relationship scan (e.g. if they later re-add us, a new room
    // will be created and we must not find this dead one first).
    // We use Future.microtask so this side-effect runs after build() returns
    // its value, keeping the build function pure.
    if (other.membership == Membership.leave) {
      final deadRoom = room;
      unawaited(Future.microtask(() async {
        try {
          await deadRoom.leave();
        } catch (_) {
          // Already left — safe to ignore.
        }
        try {
          await deadRoom.forget();
        } catch (_) {
          // Already forgotten — safe to ignore.
        }
        ref.invalidateSelf();
      }));
      return FriendshipStatus.noRelationship;
    }

    if (me.membership == Membership.invite) {
      return FriendshipStatus.recievedRequestCanRespond;
    }
    if (other.membership == Membership.invite) {
      return FriendshipStatus.sentRequestAwaitingResponse;
    }
    if (me.membership == Membership.join &&
        other.membership == Membership.join) {
      return FriendshipStatus.friends;
    }

    return FriendshipStatus.noRelationship;
  }

  @override
  Future<Room?> findRelationshipRoom() async {
    ref.read(matrixSyncProvider);

    final matrix = await ref.watch(matrixServiceProvider.future);
    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final create = room.getState('m.room.create');

      final type = create?.content['type'];

      if (type != relationshipRoomType) {
        continue;
      }

      final members = room.getParticipants();

      if (members.length != 2) continue;

      if (members.any((m) => m.id == userId)) {
        return room;
      }
    }

    return null;
  }
}
