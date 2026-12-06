import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/group_drawer.dart';
import 'package:murmr_mobile_app/app/features/contacts/send_invite.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/friendship_provider.dart';
import 'package:murmr_mobile_app/shared/user_status.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Friendship action buttons for a Matrix contact.
///
/// Watches [relationshipProvider] for [matrixId] and renders the appropriate
/// action (Add Friend / Cancel Request / Accept Request). For confirmed friends
/// it shows "Create a group with [firstName]" and "Delete contact" instead.
///
/// Split out of the profile page so `ref.watch` is never called conditionally
/// in the parent, and so the page itself stays about layout.
class RelationshipSection extends ConsumerWidget {
  /// Creates the friendship section for [profile].
  const RelationshipSection({
    super.key,
    required this.profile,
    required this.matrixId,
  });

  /// The contact whose friendship is being managed.
  final MurmrProfile profile;

  /// The contact's Matrix user ID (never null — the page only shows this
  /// section for Matrix contacts).
  final String matrixId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncRelationship = ref.watch(relationshipProvider(matrixId));

    return SizedBox(
      width: double.infinity,
      child: asyncRelationship.when(
        error: (e, _) => const Center(
          child: Text(
            'Could not load status',
            style: TextStyle(color: Colors.grey),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        data: (relationship) => _buildButton(context, ref, relationship),
      ),
    );
  }

  Widget _buildButton(
    BuildContext context,
    WidgetRef ref,
    FriendshipStatus relationship,
  ) {
    switch (relationship) {
      case FriendshipStatus.noRelationship:
        return shadcn.Button.primary(
          onPressed: () {
            shadcn.openSheet(
              context: context,
              builder: (context) =>
                  buildFriendInviteDrawer(context, ref, profile),
              position: shadcn.OverlayPosition.bottom,
            );
          },
          child: const Center(child: Text('Add Friend')),
        );

      case FriendshipStatus.sentRequestAwaitingResponse:
        return shadcn.Button.secondary(
          onPressed: () => ref
              .read(relationshipProvider(matrixId).notifier)
              .cancelUserRequest(),
          child: const Center(child: Text('Cancel Request')),
        );

      case FriendshipStatus.recievedRequestCanRespond:
        return shadcn.Button.primary(
          onPressed: () =>
              ref.read(relationshipProvider(matrixId).notifier).acceptRequest(),
          child: const Center(child: Text('Accept Request')),
        );

      case FriendshipStatus.friends:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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

      case FriendshipStatus.userIsBanned:
      case FriendshipStatus.hasBannedUser:
        return const Center(child: Text('Unavailable'));
    }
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
    // Capture the router before opening the dialog so we can pop the page
    // after the dialog is dismissed and the async operation completes.
    final router = GoRouter.of(context);

    shadcn.showDialog(
      context: context,
      builder: (ctx) => shadcn.ShadcnUI(
        child: shadcn.AlertDialog(
          title: const Text('Delete contact'),
          content: Text(
            'Remove ${profile.firstName} from your contacts? This will end your friendship.',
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
                    .read(relationshipProvider(matrixId).notifier)
                    .unfriend();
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
