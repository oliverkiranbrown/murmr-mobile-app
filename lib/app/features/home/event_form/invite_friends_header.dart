import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/providers/event_drawer_provider.dart';

/// The back / title / forward bar at the top of the invite step.
///
/// Back returns to the details step; forward moves to the confirmation step.
/// Neither touches the draft, so they are safe to tap with nothing selected.
class InviteFriendsHeader extends ConsumerWidget {
  /// Creates an [InviteFriendsHeader].
  const InviteFriendsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return // ── Header ────────────────────────────────────────────────────────
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.chevron_left, color: Color(0xFF18191B)),
            onPressed: () => ref
                .read(eventCreationPageProvider.notifier)
                .goTo(EventDrawerPage.inputDetails),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'Invite Friends',
                style: TextStyle(
                  color: Color(0xFF18191B),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Confirm selection',
            icon: const Icon(Icons.chevron_right, color: Color(0xFF18191B)),
            onPressed: () => ref
                .read(eventCreationPageProvider.notifier)
                .goTo(EventDrawerPage.confirmation),
          ),
        ],
      ),
    );
  }
}
