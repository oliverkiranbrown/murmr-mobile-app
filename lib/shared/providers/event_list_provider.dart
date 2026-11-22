import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';

/// Tuple: (event, roomId, canEdit, hasAccepted)
/// - canEdit: true if current user created the event
/// - hasAccepted: true if current user has joined the room (auto-true for creator)
final murmrEventsProvider =
    AsyncNotifierProvider.autoDispose<
      MurmrEventsNotifier,
      List<(MurmrEvent, String, bool, bool)>
    >(MurmrEventsNotifier.new);

class MurmrEventsNotifier
    extends AsyncNotifier<List<(MurmrEvent, String, bool, bool)>> {
  @override
  Future<List<(MurmrEvent, String, bool, bool)>> build() async {
    return await _grabEvents();
  }

  /// Fetches all murmr event rooms from the local Matrix cache.
  ///
  /// Returns every non-declined event room as a tuple of
  /// (event, roomId, canEdit, hasAccepted), unsorted. The home screen's
  /// grouping layer handles sorting and sectioning by time view.
  ///
  /// Rebuilds on every [matrixSyncProvider] tick so new/updated events appear
  /// immediately. Does NOT watch [dayProvider] or [timeViewProvider] — date
  /// filtering is intentionally removed; all events are returned and the UI
  /// groups them into sections.
  Future<List<(MurmrEvent, String, bool, bool)>> _grabEvents() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);

    final events = <(MurmrEvent, String, bool, bool)>[];

    final rooms = matrix.client.rooms;

    for (final room in rooms) {
      final eventState = room.getState('m.room.create');
      final type = eventState?.content['type'];

      if (type != eventRoomType) continue;

      // Skip rooms this user has declined — leave membership is preserved on
      // the server so the organiser can query it, but we hide them from the
      // invitee's feed.
      if (room.membership == Membership.leave) continue;

      final canEdit = eventState?.content['creator'] == matrix.client.userID;
      final hasAccepted = room.membership == Membership.join;

      final event = MurmrEvent.fromRoom(room);

      events.add((event, room.id, canEdit, hasAccepted));
    }

    return events;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_grabEvents);
  }
}
