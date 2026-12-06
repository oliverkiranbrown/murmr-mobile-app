// The profile page for any contact, whatever platform they are on: avatar,
// name, one row per identity, then either the friendship actions (Matrix
// contacts) or the invite actions (phone-only contacts).
//
// The sections themselves live in profile_identity_rows.dart,
// profile_relationship_section.dart and profile_invite_section.dart.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/profile_identity_rows.dart';
import 'package:murmr_mobile_app/app/features/contacts/profile_invite_section.dart';
import 'package:murmr_mobile_app/app/features/contacts/profile_relationship_section.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Profile page for any [MurmrProfile], regardless of identity type.
///
/// Renders the avatar, display name, and identity rows for Matrix, phone,
/// WhatsApp, and Instagram identities. Friendship action buttons are shown
/// only when a Matrix identity is present, since friendship requires Matrix.
class ProfilePage extends ConsumerWidget {
  /// Creates the profile page for [profile].
  const ProfilePage({super.key, required this.profile});

  /// The unified profile to display.
  final MurmrProfile profile;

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
              // Avatar — tap opens the full photo only for Matrix users.
              Center(
                child: GestureDetector(
                  onTap: matrixId != null
                      ? () => GoRouter.of(
                          context,
                        ).go('/contacts/$matrixId/profile_photo_$matrixId')
                      : null,
                  child: CachedAvatar(
                    photo: asyncPhoto,
                    initials: profileInitials(profile.displayName),
                    size: 130,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              shadcn.Text(profile.displayName).h4,
              const SizedBox(height: 12),

              ...buildProfileIdentityRows(profile),

              // Friendship actions require a Matrix identity.
              if (matrixId != null) ...[
                const SizedBox(height: 24),
                RelationshipSection(profile: profile, matrixId: matrixId),
              ],

              // Everything else (phone contacts) gets the invite actions.
              if (matrixId == null) ...[
                const SizedBox(height: 24),
                InviteNonMatrixContactSection(profile: profile),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
