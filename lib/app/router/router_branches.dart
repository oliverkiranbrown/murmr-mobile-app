part of 'router_provider.dart';

// The Settings and Home branches of the tab shell.
//
// Branch order is the single source of truth for swipe order and nav-bar
// order: 0 = Settings, 1 = Home, 2 = Contacts (see
// router_contacts_branch.dart).

/// The Settings branch: settings, then profile, account, notifications and
/// location sub-pages.
StatefulShellBranch settingsBranch() {
  // Branch 0 — Settings
  return StatefulShellBranch(
    navigatorKey: _settingsNavigatorKey,
    routes: [
      GoRoute(
        path: '/settings',
        builder: (context, state) => SettingsScreen(),
        routes: [
          GoRoute(
            path: '/profile_settings',
            pageBuilder: (context, state) =>
                CupertinoPage(child: ProfileSettingsScreen()),
            routes: [
              GoRoute(
                path: '/profile_picture',
                pageBuilder: (context, state) =>
                    CupertinoPage(child: ProfilePictureScreen()),
              ),
            ],
          ),
          GoRoute(
            path: '/account_settings',
            pageBuilder: (context, state) =>
                CupertinoPage(child: AccountSettingsScreen()),
          ),
          GoRoute(
            path: '/notifications_config_settings',
            pageBuilder: (context, state) =>
                CupertinoPage(child: NotificationsSettingsScreen()),
          ),
          GoRoute(
            path: '/location_settings',
            pageBuilder: (context, state) =>
                CupertinoPage(child: LocationSettingsScreen()),
          ),
        ],
      ),
    ],
  );
}

/// The Home branch: the feed screen, with no sub-routes.
StatefulShellBranch homeBranch() {
  // Branch 1 — Home
  return StatefulShellBranch(
    navigatorKey: _homeNavigatorKey,
    routes: [GoRoute(path: '/home', builder: (context, state) => HomeScreen())],
  );
}
