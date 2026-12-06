import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_drawer.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/hidden_contacts_provider.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Invite section shown on the profile page for contacts without a Matrix
/// account.
///
/// Displays an "Invite to murmr" button, a "Create a group with [firstName]"
/// button, and a "Delete contact" button. Delete hides the contact from the app
/// by adding their selection key to [hiddenContactsProvider] — the device
/// contact book is never modified.
class InviteNonMatrixContactSection extends ConsumerWidget {
  /// Creates the invite section for [profile].
  const InviteNonMatrixContactSection({super.key, required this.profile});

  /// The phone-only (or otherwise non-Matrix) contact to display.
  final MurmrProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        shadcn.Button.primary(
          onPressed: () => _openInviteSheet(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person_add_alt_1_outlined),
                const SizedBox(width: 8),
                Flexible(child: Text('Invite ${profile.firstName} to murmr')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: shadcn.Text(
            'Join the party against big tech 🕊️',
            textAlign: TextAlign.center,
          ).small.mono,
        ),
        const SizedBox(height: 16),
        shadcn.Button.secondary(
          onPressed: () => _openGroupDrawer(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.group_add_outlined),
                const SizedBox(width: 8),
                Flexible(
                  child: Text('Create a group with ${profile.firstName}'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        shadcn.Button.secondary(
          onPressed: () => _confirmDeleteContact(context, ref),
          child: const Center(child: Text('Delete contact')),
        ),
      ],
    );
  }

  void _openInviteSheet(BuildContext context) {
    showShareSheet(
      context,
      url: 'https://murmr.coop',
      message:
          "Hey ${profile.firstName}! I'm offa insta, but you can catch me here - https://murmr.coop. It'd be rad if you joined 🕊️",
      title: 'Invite ${profile.firstName}',
      displayUrl: 'murmr.coop',
    );
  }

  /// Opens the [GroupDrawer] in create mode with this contact pre-ticked.
  void _openGroupDrawer(BuildContext context) {
    shadcn.openSheet(
      context: context,
      builder: (context) =>
          GroupDrawer(initialSelectedIds: {profile.selectionKey}),
      position: shadcn.OverlayPosition.bottom,
    );
  }

  void _confirmDeleteContact(BuildContext context, WidgetRef ref) {
    final router = GoRouter.of(context);

    shadcn.showDialog(
      context: context,
      builder: (ctx) => shadcn.ShadcnUI(
        child: shadcn.AlertDialog(
          title: const Text('Delete contact'),
          content: Text(
            'Hide ${profile.firstName} from your contacts? '
            'They will not be notified and your device contacts are unchanged.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await ref
                    .read(hiddenContactsProvider.notifier)
                    .hide(profile.selectionKey);
                router.pop();
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}
