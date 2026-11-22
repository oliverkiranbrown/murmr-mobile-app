import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';

/// Live [MurmrEvent] for a single room, rebuilt on every Matrix sync tick.
///
/// [roomId] — the Matrix room ID (e.g. `!abc:murmr.coop`).
///
/// Returns `null` if the room is not found in the local cache (e.g. user
/// was kicked). Falls back gracefully in the UI via `valueOrNull ?? snapshot`.
///
/// Watches [matrixSyncProvider] so it rebuilds whenever a sync delivers new
/// state events (including incoming `coop.murmr.event.external_rsvp` RSVPs).
final eventDetailProvider = AsyncNotifierProvider.autoDispose
    .family<EventDetailNotifier, MurmrEvent?, String>(EventDetailNotifier.new);

class EventDetailNotifier extends AsyncNotifier<MurmrEvent?> {
  EventDetailNotifier(this.roomId);
  final String roomId;

  @override
  Future<MurmrEvent?> build() async {
    ref.watch(matrixSyncProvider);
    final matrix = await ref.watch(matrixServiceProvider.future);
    final room = matrix.client.getRoomById(roomId);
    if (room == null) return null;
    return MurmrEvent.fromRoom(room);
  }
}
