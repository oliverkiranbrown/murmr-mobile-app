import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/settings/profile/edit_profile_photo_sheet.dart';
import 'package:murmr_mobile_app/app/features/settings/profile/profile_settings_widgets.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/providers/auth_provider.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class ProfileSettingsScreen extends HookConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayname =
        ref.watch(userDisplayNameProvider).requireValue ?? 'No Name Set';

    final userId = ref.watch(userIdProvider) ?? '';

    final userProfilePhotoAsync = ref.watch(userProfilePhotoProvider);

    return Scaffold(
      appBar: AppBar(title: shadcn.Text('Profile').h4),
      body: shadcn.ShadcnUI(
        child: Padding(
          padding: EdgeInsetsGeometry.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () async {
                  GoRouter.of(
                    context,
                  ).go('/settings/profile_settings/profile_picture');
                },
                child: Center(
                  child: CachedAvatar(
                    photo: userProfilePhotoAsync,
                    initials: displayname[0].toUpperCase(),
                    size: 132,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  // Popup to edit profile pic
                  shadcn.openSheet(
                    context: context,
                    builder: (context) {
                      // Build the bottom sheet for editing profile photo
                      return buildEditProfilePhotoSheet(context, ref);
                    },
                    position: shadcn.OverlayPosition.bottom,
                  );
                },
                child: shadcn.Button.text(child: Text('Edit')),
              ),
              SizedBox(height: 32),

              /// Display Name
              ProfileFieldTile(
                label: 'Display name',
                data: displayname,
                sheet: DisplayNameSheet(initialValue: displayname),
                //data: user.displayname ?? 'No Display Name'
              ),
              SizedBox(height: 32),

              /// Username Display
              ProfileFieldTile(
                label: 'Username',
                data: userId,
                //data: user.displayname ?? 'No Display Name'
              ),
              SizedBox(height: 32),

              /// Display Name
              ProfileFieldTile(
                label: 'Phone number',
                data: displayname,
                sheet: DisplayNameSheet(initialValue: displayname),
                //data: user.displayname ?? 'No Display Name'
              ),
              SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
