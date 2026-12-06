import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_core_providers.dart';

// Pending friendship requests, derived from `coop.murmr.relationship` rooms.
//
// A request is a relationship room with exactly two participants where the
// current user has joined (outgoing) or been invited (incoming).

/// Represents a pending friendship request (either incoming or outgoing).
///
/// [room] is the `coop.murmr.relationship` room backing the request.
/// [other] is the other participant (not the current user).
class PendingRequest {
  final Room room;
  final User other;

  PendingRequest(this.room, this.other);
}

/// Returns a helper that identifies a room as a `coop.murmr.relationship` room.
///
/// Uses the immutable `m.room.create` state event, which is included in
/// stripped state and is therefore readable even when the current user has
/// only been invited (not yet joined).
bool _isRelationshipRoom(Room room) {
  final type = room.getState('m.room.create')?.content['type'] as String?;
  return type == 'coop.murmr.relationship';
}

/// Provides outgoing friendship requests: relationship rooms where the current
/// user has joined and the other participant has been invited but not yet joined.
final outgoingRequestsProvider =
    AsyncNotifierProvider<OutgoingRequestsNotifier, List<PendingRequest>>(
      OutgoingRequestsNotifier.new,
    );

/// Notifier for [outgoingRequestsProvider].
///
/// Rebuilds whenever Matrix syncs, scanning all rooms for outgoing requests.
/// Provides [cancelRequest] to retract a sent request.
class OutgoingRequestsNotifier extends AsyncNotifier<List<PendingRequest>> {
  @override
  FutureOr<List<PendingRequest>> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final pending = <PendingRequest>[];
    for (final room in matrix.client.rooms) {
      // Only consider relationship rooms — avoids false positives from event
      // rooms where an invited (not-yet-joined) member could look like a
      // pending friend request.
      if (!_isRelationshipRoom(room)) continue;

      final members = room.getParticipants();
      if (members.length != 2) continue;

      // Current user must be joined (we sent this request).
      final myMembers = members.where((m) => m.id == matrix.client.userID);
      if (myMembers.isEmpty) continue;
      if (myMembers.first.membership != Membership.join) continue;

      final other = members.firstWhere((m) => m.id != matrix.client.userID);
      // Other user must still be in the invited state.
      if (other.membership == Membership.invite) {
        pending.add(PendingRequest(room, other));
      }
    }

    return pending;
  }

  /// Cancels [req] by kicking the other user, then leaving and forgetting
  /// the relationship room. The kick revokes the invite so the other user
  /// does not see a stale request.
  Future<void> cancelRequest(PendingRequest req) async {
    await req.room.kick(req.other.id);
    await req.room.leave();
    await req.room.forget();
    ref.invalidateSelf(asReload: true);
  }
}

/// Provides incoming friendship requests: relationship rooms where the current
/// user has been invited but has not yet joined.
final incomingRequestsProvider =
    AsyncNotifierProvider<IncomingRequestsNotifier, List<PendingRequest>>(
      IncomingRequestsNotifier.new,
    );

/// Notifier for [incomingRequestsProvider].
///
/// Rebuilds whenever Matrix syncs. Provides [acceptRequest] and
/// [declineRequest] to respond to a pending friendship request.
class IncomingRequestsNotifier extends AsyncNotifier<List<PendingRequest>> {
  @override
  FutureOr<List<PendingRequest>> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    // Include Membership.leave in the participant filter so we can detect
    // the case where the inviter cancelled after sending the invite (i.e.
    // they left the room). The default filter excludes leave, which means
    // a stale invite room could appear valid if B's local cache hasn't yet
    // synced A's leave event. By explicitly checking for this state we make
    // the scan correct regardless of cache freshness.
    const broadFilter = [
      Membership.join,
      Membership.invite,
      Membership.knock,
      Membership.leave,
    ];

    final incoming = <PendingRequest>[];
    for (final room in matrix.client.rooms) {
      // `m.room.create` is a stripped state event, so it is available even
      // when the current user has only been invited and not yet joined.
      if (!_isRelationshipRoom(room)) continue;

      final members = room.getParticipants(broadFilter);
      if (members.length != 2) continue;

      // Current user must be in the invited state.
      final myMembers = members.where((m) => m.id == matrix.client.userID);
      if (myMembers.isEmpty) continue;
      if (myMembers.first.membership != Membership.invite) continue;

      final other = members.firstWhere((m) => m.id != matrix.client.userID);

      // The inviter left after sending the request — they retracted it.
      // Schedule a decline of this stale invite so the dead room is removed
      // from the local cache and cannot shadow a future request from the same
      // user. Future.microtask defers the side-effect until after build()
      // returns, keeping this function pure.
      if (other.membership == Membership.leave) {
        final staleRoom = room;
        unawaited(
          Future.microtask(() async {
            try {
              await staleRoom.leave();
            } catch (_) {
              // Already declined — safe to ignore.
            }
            try {
              await staleRoom.forget();
            } catch (_) {
              // Already forgotten — safe to ignore.
            }
            ref.invalidateSelf(asReload: true);
          }),
        );
        continue;
      }

      incoming.add(PendingRequest(room, other));
    }

    return incoming;
  }

  /// Accepts an incoming friendship request by joining the relationship room.
  ///
  /// Joining promotes the current user's membership from `invite` to `join`,
  /// which both users are now `join` — the canonical "friends" state per the
  /// murmr architecture. Invalidates this provider so the UI updates.
  Future<void> acceptRequest(PendingRequest req) async {
    await req.room.join();
    ref.invalidateSelf(asReload: true);
  }

  /// Declines an incoming friendship request by leaving and forgetting the room.
  ///
  /// Leaves the room on the server and removes it from the local cache.
  /// Invalidates this provider so the UI updates.
  Future<void> declineRequest(PendingRequest req) async {
    await req.room.leave();
    await req.room.forget();
    ref.invalidateSelf(asReload: true);
  }
}
