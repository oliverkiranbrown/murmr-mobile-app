import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:murmr_mobile_app/providers/friendship_provider.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/ui/components/share_app_sheet.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:murmr_mobile_app/utils/user_status.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'send_invite.dart';

/// Profile page for any [MurmrProfile], regardless of identity type.
///
/// Renders the avatar, display name, and identity rows for Matrix, phone,
/// WhatsApp, and Instagram identities. Friendship action buttons are shown
/// only when a Matrix identity is present, since friendship requires Matrix.
///
/// [profile] — the unified profile to display.
class ProfilePage extends ConsumerWidget {
  final MurmrProfile profile;
  const ProfilePage({super.key, required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matrixId = profile.matrixUserId;
    final asyncPhoto = ref.watch(profilePhotoProvider(matrixId));

    return shadcn.ShadcnUI(
      child: Scaffold(
        appBar: AppBar(title: shadcn.Text(profile.displayName).h4),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar — tap opens full photo only for Matrix users.
              Center(
                child: GestureDetector(
                  onTap: matrixId != null
                      ? () => GoRouter.of(
                          context,
                        ).go('/contacts/$matrixId/profile_photo_$matrixId')
                      : null,
                  child: asyncPhoto.when(
                    data: (image) => shadcn.Avatar(
                      initials: _initials(profile.displayName),
                      provider: image != null ? MemoryImage(image.data) : null,
                      size: 130,
                    ),
                    error: (_, __) => shadcn.Avatar(
                      initials: _initials(profile.displayName),
                      size: 130,
                    ),
                    loading: () => const SizedBox(
                      width: 130,
                      height: 130,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              shadcn.Text(profile.displayName).h4,
              const SizedBox(height: 12),

              // One row per platform identity present on this profile.
              ..._buildIdentityRows(profile),

              // Friendship buttons — Matrix contacts only.
              if (matrixId != null) ...[
                const SizedBox(height: 24),
                _RelationshipSection(profile: profile, matrixId: matrixId),
              ],

              // Invite button for non-Matrix contacts (i.e. phone numbers)
              if (matrixId == null) ...[
                const SizedBox(height: 24),
                _InviteNonMatrixContactSection(profile: profile),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Returns the first letter of [name], or '?' if empty.
  static String _initials(String name) =>
      name.isNotEmpty ? name[0].toUpperCase() : '?';

  /// Builds identity-info rows for each platform present in [profile].
  ///
  /// Skips [MurmrIdentitySource.webRsvp] since those are event-context only
  /// and shouldn't appear on a general profile page.
  static List<Widget> _buildIdentityRows(MurmrProfile profile) {
    final rows = <Widget>[];
    for (final identity in profile.identities) {
      switch (identity.source) {
        case MurmrIdentitySource.matrix:
          if (identity.matrixUserId != null) {
            rows.add(
              _IdentityRow(
                icon: Icons.person_outline,
                label: identity.matrixUserId!,
              ),
            );
          }
        case MurmrIdentitySource.phone:
          if (identity.phoneNumber != null) {
            rows.add(
              _IdentityRow(
                icon: Icons.phone_outlined,
                label: identity.phoneNumber!,
              ),
            );
          }
        case MurmrIdentitySource.whatsapp:
          if (identity.phoneNumber != null) {
            rows.add(
              _IdentityRow(
                icon: Icons.chat_bubble_outline,
                label: '${identity.phoneNumber!} (WhatsApp)',
              ),
            );
          }
        case MurmrIdentitySource.instagram:
          rows.add(
            _IdentityRow(
              icon: Icons.grid_view_outlined,
              label: '${identity.displayName} (Instagram)',
            ),
          );
        case MurmrIdentitySource.webRsvp:
          break; // not shown on profile pages
      }
    }
    return rows;
  }
}

/// A single labelled identity row with an icon and a text label.
class _IdentityRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _IdentityRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Flexible(child: shadcn.Text(label).muted.mono),
        ],
      ),
    );
  }
}

/// Friendship action buttons for a Matrix contact.
///
/// Watches [relationshipProvider] for [matrixId] and renders the appropriate
/// action (Add Friend / Cancel Request / Accept Request / Unfriend).
/// Extracted into its own widget so [ref.watch] is not called conditionally
/// in the parent.
class _RelationshipSection extends ConsumerWidget {
  final MurmrProfile profile;
  final String matrixId;

  const _RelationshipSection({required this.profile, required this.matrixId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncRelationship = ref.watch(relationshipProvider(matrixId));

    return SizedBox(
      width: double.infinity,
      child: asyncRelationship.when(
        error: (e, _) => Center(child: Text('Error: $e')),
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
        return shadcn.Button.secondary(
          onPressed: () => _confirmUnfriend(context, ref),
          child: const Center(child: Text('Unfriend')),
        );

      case FriendshipStatus.userIsBanned:
      case FriendshipStatus.hasBannedUser:
        return const Center(child: Text('Unavailable'));
    }
  }

  void _confirmUnfriend(BuildContext context, WidgetRef ref) {
    shadcn.showDialog(
      context: context,
      builder: (ctx) => shadcn.ShadcnUI(
        child: shadcn.AlertDialog(
          title: const Text('Remove friend'),
          content: Text(
            'Are you sure you want to unfriend ${profile.firstName}?',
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
              },
              child: const Text('Unfriend'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Invite section shown on the profile page for contacts without a Matrix account.
///
/// Displays a primary "Invite to murmr" button that opens the share sheet
/// pre-filled with a personalised message including the contact's display name.
/// A subtitle clarifies that the contact will receive a download link.
///
/// [profile] — the phone-only (or non-Matrix) contact to invite.
class _InviteNonMatrixContactSection extends StatelessWidget {
  final MurmrProfile profile;

  const _InviteNonMatrixContactSection({required this.profile});

  @override
  Widget build(BuildContext context) {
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
            "Join the party against big tech 🕊️",
            textAlign: TextAlign.center,
          ).small.mono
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
}
