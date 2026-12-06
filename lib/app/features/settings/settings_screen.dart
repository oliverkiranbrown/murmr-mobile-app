import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/settings/settings_rows.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:murmr_mobile_app/shared/providers/auth_provider.dart';
import 'package:murmr_mobile_app/shared/ui/cached_avatar.dart';
import 'package:murmr_mobile_app/shared/ui/share_app_sheet.dart';
import 'package:murmr_mobile_app/shared/ui/warning_popup.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Screen for Settings
///
/// TODO:
/// - Add a profile management section once user authentication working.
/// - Ability to update main location / location preferences.
class SettingsScreen extends HookConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider);

    //final userPrfoile = ref.watch(userProfileProvider);

    final asyncDisplayName = ref.watch(userDisplayNameProvider);

    final aysncProfilePhoto = ref.watch(userProfilePhotoProvider);

    return Scaffold(
      appBar: AppBar(title: shadcn.Text('Settings').h4),
      body: shadcn.ShadcnUI(
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),

          /// Split settings into three
          child: Column(
            children: [
              // -------- Top Third --------------------
              GestureDetector(
                onTap: () async {
                  GoRouter.of(context).go('/settings/profile_settings');
                },
                child: asyncDisplayName.when(
                  skipLoadingOnReload: true,
                  data: (displayname) {
                    return Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: CachedAvatar(
                            photo: aysncProfilePhoto,
                            initials: displayname != null
                                ? displayname[0].toUpperCase()
                                : userId![0].toUpperCase(),
                            size: 90,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              /// Display Name
                              Text(
                                displayname ?? userId!,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ).h3,

                              /// Server handle
                              Text(
                                userId ?? 'No user id',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ).mono,
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                  error: (e, _) => Center(child: Text('Error: $e')),
                  loading: () => Center(child: CircularProgressIndicator()),
                ),
              ),

              SizedBox(height: 30),
              // ----------- Middle Third -------------
              Column(
                children: [
                  IconSettingsRow(
                    icon: shadcn.BootstrapIcons.key,
                    label: 'Account',
                    route: '/settings/account_settings',
                    showArrow: true,
                  ),
                  IconSettingsRow(
                    icon: shadcn.BootstrapIcons.bell,
                    label: 'Notifications',
                    route: '/settings/notifications_config_settings',
                    showArrow: true,
                  ),
                  IconSettingsRow(
                    icon: shadcn.BootstrapIcons.house,
                    label: 'Location',
                    route: '/settings/location_settings',
                    showArrow: true,
                  ),
                ],
              ),
              SizedBox(height: 20),

              // ---------- Bottom Third -------------
              Column(
                children: [
                  BasicSettingsRow(
                    label: 'About',
                    onTap: () async {
                      try {
                        await FlutterWebAuth2.authenticate(
                          url: 'https://murmr.coop/about',
                          callbackUrlScheme: 'murmr',
                        );
                      } on PlatformException catch (e) {
                        if (e.code == 'CANCELED') return;
                        rethrow;
                      }
                    },
                  ),
                  // TODO: implement an onboarding flow
                  // BasicSettingsRow(
                  //   label: 'How to',
                  //   onTap: () {
                  //     context.go('/onboarding');
                  //   },
                  // ),
                  BasicSettingsRow(
                    label: 'Share',
                    onTap: () => showShareAppSheet(context),
                  ),
                  BasicSettingsRow(
                    label: 'Log out',
                    onTap: () {
                      showConfirmDialog(
                        context: context,
                        title: 'Are you sure?',
                        description: 'Do you want to log out of your profile?',
                        confirmLabel: 'Log Out',
                        onConfirm: () {
                          ref.read(authStateProvider.notifier).signOut();
                        },
                      );
                    },
                  ),
                  SizedBox(width: 32),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
