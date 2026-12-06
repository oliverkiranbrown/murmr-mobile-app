import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:matrix/matrix.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/matrix_room_types.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/profile_id_map.dart';
import 'package:murmr_mobile_app/shared/providers/event_draft_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_list_provider.dart';

part 'event_actions_rsvp.dart';
part 'event_actions_state.dart';

/// Don't hold state, just send actions off
final murmrEventActionsProvider = Provider<MurmrEventActions>((ref) {
  return MurmrEventActions(ref);
});

class MurmrEventActions {
  MurmrEventActions(this.ref);
  final Ref ref;

  /// Creates a new murmr event room and returns the new Matrix room ID.
  ///
  /// [event] — the event data to persist as Matrix room state.
  ///
  /// Side effects: resets [eventDraftProvider] and invalidates
  /// [murmrEventsProvider]. Navigation after sending is the caller's
  /// responsibility.
  ///
  /// Returns the Matrix room ID of the newly created room.
  ///
  /// Throws [MatrixException] if the server rejects room creation.
  Future<String> sendEvent(MurmrEvent event) async {
    final matrix = await ref.read(matrixServiceProvider.future);

    /// If users have a matrix account, invite them.
    final matrixInvitees = profileToMatrixIds(event.invitedUsers);

    // Always invite the hookshot bot so it can write state events for external
    // invite lookups. It auto-joins via the appservice registration.
    matrixInvitees.add(externalInviteBotId);

    // Stamp the current user as the sole organiser before persisting.
    final eventWithOrganiser = event.copyWith(
      organisers: [matrix.client.userID!],
    );

    final roomId = await matrix.client.createRoom(
      creationContent: {'type': eventRoomType},
      initialState: [
        StateEvent(
          type: eventRoomType,
          content: eventWithOrganiser.toJson(),
          stateKey: eventDetailsStateEventType,
        ),
        // Minimal public-safe projection (title/schedule/location/RSVP count)
        // for hookshot and the Next.js public-link page — see
        // eventExternalSummaryStateEventType for why this is data
        // minimisation, not a hard access boundary.
        StateEvent(
          type: eventRoomType,
          content: eventWithOrganiser.toExternalSummaryJson(),
          stateKey: eventExternalSummaryStateEventType,
        ),
        // Grant the hookshot bot power level 50 so it can write state events.
        // state_default is 50 in Matrix defaults, so this is the minimum required.
        // All other power level defaults are preserved explicitly because
        // including m.room.power_levels in initialState replaces the server default.
        StateEvent(
          type: 'm.room.power_levels',
          stateKey: '',
          content: {
            'users': {matrix.client.userID!: 100, externalInviteBotId: 50},
            'users_default': 0,
            'events_default': 0,
            'state_default': 50,
            'ban': 50,
            'kick': 50,
            'redact': 50,
            'invite': 0,
          },
        ),
        // Seed the external-RSVP state event type so the Next.js site can
        // detect that this room supports external RSVPs without waiting for
        // the first real RSVP to arrive.  Individual RSVPs are written as
        // separate state events keyed by phone number or UUID (stateKey != "").
        // This init entry (stateKey == "") is skipped when reading RSVPs in
        // MurmrEvent.fromRoom().
        StateEvent(
          type: rsvpStateEventType,
          stateKey: '',
          content: {
            'version': 1,
            'description':
                'Seed event. Individual RSVPs are keyed by phone or UUID.',
          },
        ),
        // Persist the organiser's "Public link" choice from the creation
        // drawer — off by default. See eventPublicLinkStateEventType.
        StateEvent(
          type: eventRoomType,
          stateKey: eventPublicLinkStateEventType,
          content: eventWithOrganiser.toPublicLinkJson(),
        ),
      ],
      invite: matrixInvitees,
      name: event.title,
      topic: event.description,
    );

    ref.read(eventDraftProvider.notifier).reset();
    ref.invalidate(murmrEventsProvider);

    return roomId;
  }
}
