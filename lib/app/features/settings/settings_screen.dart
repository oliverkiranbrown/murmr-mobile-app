import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
import 'package:hudl_mobile_app/matrix/matrix_providers.dart';
import 'package:hudl_mobile_app/ui/atoms/buildAvatar.dart';
import 'package:matrix/matrix_api_lite/generated/model.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:hooks_riverpod/hooks_riverpod.dart';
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

    // Assuming user logged in, could throw an error?
    //final user = ref.watch(userProfileProvider).requireValue;
    //final userId = ref.watch(userIdProvider);

    // grab client
    //final matrix = await ref.watch(matrixServiceProvider.future);
    final userId = ref.watch(userIdProvider);

    //final user = matrix.client.

    return Scaffold(
      appBar: AppBar(
        title: shadcn.Text('Settings').h4,
      ),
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
                  //print("Avatar Url ${user.avatarUrl}");

                  //if (userId == null) return;
                  //final userProfile = matrix.client.getProfileField(userId.toString(), 'avatar_url')

                  //final matrix = await ref.watch(matrixServiceProvider.future);

                  // final result = await matrix.client.getProfileField(
                  //    userId ?? 'no user id', 'avatar_url');

                  // print(result.entries);

                  // final result1 = await matrix.client.getProfileField(
                  //   userId ?? 'no user id', 'displayname');

                  // print(result1.entries);

                  //print(user.avatarUrl);

                
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // buildAvatar(
                    //   matrix.client.getProfileField(userId, 'displayname'),
                    //   matrix.client.getProfileField(userId, 'avatar_url')
                    // ),
                    SizedBox(width: 16,),
                    Column(
                      children: [
                        /// Display Name
                        Text(
                          //user.displayname ??
                          'No display name'
                        ).h3,
                        /// Server handle
                        Text(
                          userId ??
                          'No user id'
                        ),
                        /// Noot-noot
                        //Text('big-fish-melted'),
                      ],
                    )
                  ],
                ),
              ),

              SizedBox(height: 30),
              // ----------- Middle Third -------------
              Column(
                children: [
                  _SettingsRow(
                    icon: shadcn.BootstrapIcons.person,
                    label: 'Account',
                    route: '/settings/account_settings',
                    showArrow: true,
                  ),
                  _SettingsRow(
                    icon: shadcn.BootstrapIcons.bell, 
                    label: 'Notifications', 
                    route: '/settings/notifications_config_settings',
                    showArrow: true
                  ),
                  _SettingsRow(
                    icon: shadcn.BootstrapIcons.house, 
                    label: 'Location', 
                    route: '/settings/location_settings',
                    showArrow: true
                  ),
                ],
              ),
              SizedBox(height: 20,),


              // ---------- Bottom Third -------------
              Column(
                children: [
                  _PlainSettingsRow(
                    label: 'How to',
                    route: '/login_signup',
                    logOut: false,
                  ),
                  _PlainSettingsRow(
                    label: 'Share this app',
                    route: '/login_signup',
                    logOut: false,
                  ),
                  _PlainSettingsRow(
                    label: 'Log out',
                    route: '',
                    logOut: true,
                  ),
                  SizedBox(width: 32,),
                  _testWidget()
                ],
              )
            ],
          ),
        )
      ),
    );
  }
}



class _testWidget extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final userProfileAsync = ref.watch(userProfileProvider);
    // TODO: implement build
    return userProfileAsync.when(
      data: (user) => buildAvatar(user), 
      error: (e, _) => CircularProgressIndicator(), 
      loading: () => Icon(Icons.error)
    );
  }
}

class _SettingsRow extends ConsumerWidget {
  final IconData icon;
  final String label;
  final String route;
  final bool showArrow;

  const _SettingsRow({
    required this.icon, 
    required this.label,
    required this.route,
    required this.showArrow
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return shadcn.Button(
      style: shadcn.ButtonVariance.ghost,
      onPressed: () => _goTo(context),
      child: Row(
        children: [
          Icon(icon, size: 20,),
          const SizedBox(width: 16,),
          Expanded(child: shadcn.Text(label)),
          if (showArrow) 
            const Icon(Icons.chevron_right)
        ],
      ), 
    );
  }

  void _goTo(BuildContext context) {
    GoRouter.of(context).go(route);
  }
}

class _PlainSettingsRow extends ConsumerWidget {
  final String label;
  final String route;
  final bool logOut;

  const _PlainSettingsRow({
    required this.label,
    required this.route,
    required this.logOut
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return shadcn.Button(
      onPressed: () {
        if (logOut == false) {
          _goTo(context); 
        }
        else {
          // Update the state
          showConfirmDialog(
            context: context,
            title: 'Are you sure?',
            description: 'Do you want to log out of your profile?',
            confirmLabel: 'Log Out',
            onConfirm: () {
              ref.read(authStateProvider.notifier).signOut();
            },
          );
        }
      },
      style: shadcn.ButtonVariance.ghost, 
      child: Align(
        alignment: Alignment.centerLeft,
        child: shadcn.Text(label),
      ),
    );
  }

  void _goTo(BuildContext context) {
    GoRouter.of(context).go(route);
  }
}