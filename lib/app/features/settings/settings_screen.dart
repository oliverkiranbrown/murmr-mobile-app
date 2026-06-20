import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:murmr_mobile_app/providers/auth_provider.dart';
import 'package:murmr_mobile_app/providers/matrix_providers.dart';
import 'package:murmr_mobile_app/ui/components/share_app_sheet.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import '../../../ui/components/warning_popup.dart';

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
                  data: (displayname) {
                    return Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: aysncProfilePhoto.when(
                            data: (image) {
                              return shadcn.Avatar(
                                initials: displayname != null
                                    ? displayname[0].toUpperCase()
                                    : userId![0].toUpperCase(),
                                provider: image != null
                                    ? MemoryImage(image.data)
                                    : null,
                                size: 90,
                              );
                            },
                            error: (e, _) => Text('Error $e'),
                            loading: () => CircularProgressIndicator(),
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
                  _IconSettingsRow(
                    icon: shadcn.BootstrapIcons.key,
                    label: 'Account',
                    route: '/settings/account_settings',
                    showArrow: true,
                  ),
                  _IconSettingsRow(
                    icon: shadcn.BootstrapIcons.bell,
                    label: 'Notifications',
                    route: '/settings/notifications_config_settings',
                    showArrow: true,
                  ),
                  _IconSettingsRow(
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
                  _BasicSettingsRow(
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
                  _BasicSettingsRow(
                    label: 'How to',
                    onTap: () {
                      context.go('/onboarding');
                    },
                  ),
                  _BasicSettingsRow(
                    label: 'Share',
                    onTap: () => showShareAppSheet(context),
                  ),
                  _BasicSettingsRow(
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

class _IconSettingsRow extends ConsumerWidget {
  final IconData icon;
  final String label;
  final String route;
  final bool showArrow;

  const _IconSettingsRow({
    required this.icon,
    required this.label,
    required this.route,
    required this.showArrow,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return shadcn.Button(
      style: shadcn.ButtonVariance.ghost,
      onPressed: () => _goTo(context),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 16),
          Expanded(child: shadcn.Text(label)),
          if (showArrow) const Icon(Icons.chevron_right),
        ],
      ),
    );
  }

  void _goTo(BuildContext context) {
    GoRouter.of(context).go(route);
  }
}

class _BasicSettingsRow extends ConsumerWidget {
  final String label;
  final Function() onTap;

  const _BasicSettingsRow({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return shadcn.Button(
      style: shadcn.ButtonVariance.ghost,
      onPressed: onTap,
      child: Align(alignment: Alignment.centerLeft, child: shadcn.Text(label)),
    );
  }
}
