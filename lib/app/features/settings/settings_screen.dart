import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Screen for Settings
/// 
/// TODO:
/// - Add a profile management section once user authentication working. 
/// - Ability to update main location / location preferences. 
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                onTap: () {
                  GoRouter.of(context).go('/settings/profile_settings');
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    shadcn.Avatar(
                      backgroundColor: Colors.red,
                      // Helper to derive initials from a username or full name.
                      initials: 'OB',
                      provider: const NetworkImage(
                          'https://avatars.githubusercontent.com/u/64018564?v=4'),
                      size: 100,
                    ),
                    SizedBox(width: 32,),
                    Column(
                      children: [
                        /// Display Name
                        Text('Joe Bloggs').h3,
                        /// Server handle
                        Text('@admin:example.org'),
                        /// Noot-noot
                        Text('big-fish-melted'),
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
                ],
              )
            ],
          ),
        )
      ),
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
          shadcn.showDialog(
            context: context, 
            builder: (context) {
              return shadcn.AlertDialog(
                title: const Text('Are you sure?'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Do you want to log out of your profile?'),
                    const SizedBox(height: 16,),
                  ],
                ),
                actions: [
                  shadcn.GhostButton(
                    child: Text('Cancel'),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                  shadcn.DestructiveButton(
                    child: Text('Log Out'),
                    onPressed: () {
                      ref.watch(authStateProvider.notifier).signOut(); 
                    }
                  )
                ],
              );
            }
          ); 
        }
      } ,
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