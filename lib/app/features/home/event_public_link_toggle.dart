import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Creator-only switch controlling whether this event has a public,
/// unauthenticated web link.
///
/// Writes [eventPublicLinkStateEventType] immediately via
/// [MurmrEventActions.setPublicLinkEnabled] on toggle — a standalone,
/// immediate-effect action independent of the edit-draft flow.
///
/// [roomId] — the Matrix room ID of the event.
/// [event] — current event data; [MurmrEvent.isPubliclyShared] seeds the
///   switch's value.
class PublicLinkToggle extends ConsumerWidget {
  const PublicLinkToggle({
    super.key,
    required this.roomId,
    required this.event,
  });

  final String roomId;
  final MurmrEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Public link',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 2),
              Text(
                'Anyone with the link can see the title, time, location, '
                'and RSVP count — not the guest list',
                style: TextStyle(fontSize: 12, color: Color(0xFF797D86)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        shadcn.Switch(
          value: event.isPubliclyShared,
          onChanged: (enabled) => ref
              .read(murmrEventActionsProvider)
              .setPublicLinkEnabled(roomId, enabled),
        ),
      ],
    );
  }
}
