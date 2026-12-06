import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Bottom bar shown to invitees: Accept/Decline when pending, Withdraw when
/// already accepted.
///
/// [roomId] — Matrix room ID of the event.
/// [hasAccepted] — Whether the current user has already joined.
class InviteeBottomBar extends ConsumerWidget {
  const InviteeBottomBar({
    super.key,
    required this.roomId,
    required this.hasAccepted,
  });

  final String roomId;
  final bool hasAccepted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(murmrEventActionsProvider);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: hasAccepted
            ? SizedBox(
                width: double.infinity,
                child: shadcn.Button(
                  style: const shadcn.ButtonStyle(
                    variance: shadcn.ButtonVariance.secondary,
                    size: shadcn.ButtonSize.large,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    actions.declineEvent(roomId);
                  },
                  child: Text(
                    'Withdraw RSVP',
                    style: TextStyle(color: Colors.red.shade700),
                  ).center().h4,
                ),
              )
            : Row(
                children: [
                  Expanded(
                    child: shadcn.IconButton(
                      variance: shadcn.ButtonVariance.destructive,
                      icon: const Icon(Icons.cancel),
                      onPressed: () {
                        Navigator.pop(context);
                        actions.declineEvent(roomId);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: shadcn.IconButton(
                      variance: shadcn.ButtonVariance.primary,
                      icon: const Icon(shadcn.BootstrapIcons.check),
                      onPressed: () {
                        Navigator.pop(context);
                        actions.acceptEvent(roomId);
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
