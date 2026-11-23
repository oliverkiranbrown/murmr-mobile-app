import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/auth/login_signup.dart';
import 'package:murmr_mobile_app/app/features/contacts/contacts_screen.dart';
import 'package:murmr_mobile_app/app/features/contacts/profile_page.dart';
import 'package:murmr_mobile_app/app/features/contacts/profile_picture.dart';
import 'package:murmr_mobile_app/app/features/contacts/requests_screen.dart';
import 'package:murmr_mobile_app/app/features/contacts/search_screen.dart';
import 'package:murmr_mobile_app/app/features/home/event_screen.dart';
import 'package:murmr_mobile_app/app/features/home/home_screen.dart';
import 'package:murmr_mobile_app/app/features/onboarding/onboarding_flow.dart';
import 'package:murmr_mobile_app/app/features/settings/account/account_screen.dart';
import 'package:murmr_mobile_app/app/features/settings/location/location_screen.dart';
import 'package:murmr_mobile_app/app/features/settings/notifications/notifications_config_screen.dart';
import 'package:murmr_mobile_app/app/features/settings/profile/profile_picture_screen.dart';
import 'package:murmr_mobile_app/app/features/settings/profile/profile_screen.dart';
import 'package:murmr_mobile_app/app/features/settings/settings_screen.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/models/murmr_profile.dart';
import 'package:murmr_mobile_app/shared/providers/auth_provider.dart';
import 'package:murmr_mobile_app/shared/providers/router_refresh_provider.dart';
import 'package:murmr_mobile_app/shared/ui/navbar.dart';
import 'package:murmr_mobile_app/shared/ui/tab_page_view.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

// One navigator key per branch — required by StatefulShellRoute.
final GlobalKey<NavigatorState> _settingsNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'settings');
final GlobalKey<NavigatorState> _homeNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'home');
final GlobalKey<NavigatorState> _contactsNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'contacts');

/// Provides the app's [GoRouter] instance.
///
/// Watches [authStateProvider] and [routerRefreshProvider] to redirect
/// unauthenticated users to `/login_signup`. The shell uses a
/// [StatefulShellRoute] so each branch (Settings, Home, Contacts) keeps its
/// own navigator stack and the [TabPageView] can swipe between them without
/// losing state.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authStateProvider);
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    refreshListenable: refresh,
    initialLocation: '/home',
    debugLogDiagnostics: true,

    redirect: (context, state) {
      if (auth.isLoading) return '/login_signup';

      final isLoggedIn = auth.value == AuthState.authenticated;
      final isLoggingIn = state.matchedLocation == '/login_signup';

      if (!isLoggedIn && !isLoggingIn) return '/login_signup';
      if (isLoggedIn && isLoggingIn) return '/home';

      return null;
    },

    routes: [
      // Branch order is the single source of truth for swipe order and nav-bar
      // order: 0 = Settings, 1 = Home, 2 = Contacts.
      StatefulShellRoute(
        builder: (context, state, navigationShell) =>
            ScaffoldWithNavBar(navigationShell: navigationShell),
        // Replaces the default IndexedStack with a swipeable PageView.
        navigatorContainerBuilder: (context, navigationShell, children) =>
            TabPageView(navigationShell: navigationShell, children: children),
        branches: [
          // Branch 0 — Settings
          StatefulShellBranch(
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
          ),

          // Branch 1 — Home
          StatefulShellBranch(
            navigatorKey: _homeNavigatorKey,
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => HomeScreen(),
              ),
            ],
          ),

          // Branch 2 — Contacts
          StatefulShellBranch(
            navigatorKey: _contactsNavigatorKey,
            routes: [
              GoRoute(
                path: '/contacts',
                builder: (context, state) => ContactsScreen(),
                routes: [
                  GoRoute(
                    path: '/search',
                    pageBuilder: (context, state) =>
                        CupertinoPage(child: SearchScreen()),
                    routes: [
                      GoRoute(
                        path: '/:userId',
                        pageBuilder: (context, state) {
                          final extra = state.extra;
                          final page = extra is MurmrProfile
                              ? ProfilePage(profile: extra)
                              : ProfilePage(
                                  profile: MurmrProfile(
                                    identities: [
                                      MurmrIdentity(
                                        source: MurmrIdentitySource.matrix,
                                        matrixUserId:
                                            state.pathParameters['userId']!,
                                        displayName:
                                            state.pathParameters['userId']!,
                                        rsvpStatus: RsvpStatus.pending,
                                      ),
                                    ],
                                  ),
                                );
                          return CupertinoPage(child: page);
                        },
                        routes: [
                          GoRoute(
                            path: '/profile_photo_:userId',
                            pageBuilder: (context, state) => CupertinoPage(
                              child: ProfilePicturePage(
                                userId: state.pathParameters['userId']!,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: '/requests',
                    pageBuilder: (context, state) =>
                        CupertinoPage(child: RequestsScreen()),
                    routes: [
                      GoRoute(
                        path: '/:userId',
                        pageBuilder: (context, state) {
                          final extra = state.extra;
                          final page = extra is MurmrProfile
                              ? ProfilePage(profile: extra)
                              : ProfilePage(
                                  profile: MurmrProfile(
                                    identities: [
                                      MurmrIdentity(
                                        source: MurmrIdentitySource.matrix,
                                        matrixUserId:
                                            state.pathParameters['userId']!,
                                        displayName:
                                            state.pathParameters['userId']!,
                                        rsvpStatus: RsvpStatus.pending,
                                      ),
                                    ],
                                  ),
                                );
                          return CupertinoPage(child: page);
                        },
                        routes: [
                          GoRoute(
                            path: '/profile_photo_:userId',
                            pageBuilder: (context, state) => CupertinoPage(
                              child: ProfilePicturePage(
                                userId: state.pathParameters['userId']!,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: '/:userId',
                    pageBuilder: (context, state) {
                      final extra = state.extra;
                      final page = extra is MurmrProfile
                          ? ProfilePage(profile: extra)
                          : ProfilePage(
                              profile: MurmrProfile(
                                identities: [
                                  MurmrIdentity(
                                    source: MurmrIdentitySource.matrix,
                                    matrixUserId:
                                        state.pathParameters['userId']!,
                                    displayName:
                                        state.pathParameters['userId']!,
                                    rsvpStatus: RsvpStatus.pending,
                                  ),
                                ],
                              ),
                            );
                      return CupertinoPage(child: page);
                    },
                    routes: [
                      GoRoute(
                        path: '/profile_photo_:userId',
                        pageBuilder: (context, state) => CupertinoPage(
                          child: ProfilePicturePage(
                            userId: state.pathParameters['userId']!,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // Full-screen event detail — outside the shell so no navbar is shown.
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/event',
        pageBuilder: (context, state) {
          final args =
              state.extra!
                  as ({
                    String roomId,
                    MurmrEvent event,
                    bool canEdit,
                    bool hasAccepted,
                  });
          return CupertinoPage(
            child: EventScreen(
              roomId: args.roomId,
              event: args.event,
              canEdit: args.canEdit,
              hasAccepted: args.hasAccepted,
            ),
          );
        },
      ),

      GoRoute(
        path: '/login_signup',
        builder: (context, state) => LoginSignupScreen(),
      ),

      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) =>
            CupertinoPage(child: OnboardingFlow()),
      ),
    ],
  );
});
