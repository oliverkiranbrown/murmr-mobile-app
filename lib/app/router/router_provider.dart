import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/contacts/requests_screen.dart';
import 'package:murmr_mobile_app/app/features/home/event_screen.dart';
import 'package:murmr_mobile_app/app/features/onboarding/onboarding_flow.dart';
import 'package:murmr_mobile_app/app/features/settings/profile/profile_picture_screen.dart';
import 'package:murmr_mobile_app/providers/auth_provider.dart';
import 'package:murmr_mobile_app/providers/router_refresh_provider.dart';
import 'package:murmr_mobile_app/utils/murmr_event.dart';
import 'package:murmr_mobile_app/utils/murmr_profile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import '../../ui/components/navbar.dart';
import '../features/home/home_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/contacts/contacts_screen.dart';
import '../features/auth/login_signup.dart';
import '../features/settings/profile/profile_screen.dart';
import '../features/settings/account/account_screen.dart';
import '../features/settings/notifications/notifications_config_screen.dart';
import '../features/settings/location/location_screen.dart';
import '../features/contacts/profile_page.dart';
import '../features/contacts/search_screen.dart';
import '../features/contacts/profile_picture.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'shell',
);

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authStateProvider);
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    refreshListenable: refresh,
    initialLocation: '/home',
    debugLogDiagnostics: true,

    redirect: (context, state) {
      // While resolving auth, block nav
      if (auth.isLoading) return '/login_signup';

      final isLoggedIn = auth.value == AuthState.authenticated;
      final isLoggingIn = state.matchedLocation == '/login_signup';

      if (!isLoggedIn && !isLoggingIn) return '/login_signup';
      if (isLoggedIn && isLoggingIn) return '/home';

      return null;
    },

    routes: [
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => ScaffoldWithNavBar(child: child),
        routes: [
          GoRoute(
            path: '/contacts',
            builder: (context, state) => ContactsScreen(),
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => SearchScreen(),
                routes: [
                  // profiles under search screen
                  GoRoute(
                    path: '/:userId',
                    builder: (context, state) {
                      final extra = state.extra;
                      if (extra is MurmrProfile) {
                        return ProfilePage(profile: extra);
                      }
                      final userId = state.pathParameters['userId']!;
                      return ProfilePage(
                        profile: MurmrProfile(
                          identities: [
                            MurmrIdentity(
                              source: MurmrIdentitySource.matrix,
                              matrixUserId: userId,
                              displayName: userId,
                              rsvpStatus: RsvpStatus.pending,
                            ),
                          ],
                        ),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: '/profile_photo_:userId',
                        builder: (context, state) {
                          final userId = state.pathParameters['userId']!;
                          return ProfilePicturePage(userId: userId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: '/requests',
                builder: (context, state) => RequestsScreen(),
                routes: [
                  // Profile screen from requests
                  GoRoute(
                    path: '/:userId',
                    builder: (context, state) {
                      final extra = state.extra;
                      if (extra is MurmrProfile) {
                        return ProfilePage(profile: extra);
                      }
                      final userId = state.pathParameters['userId']!;
                      return ProfilePage(
                        profile: MurmrProfile(
                          identities: [
                            MurmrIdentity(
                              source: MurmrIdentitySource.matrix,
                              matrixUserId: userId,
                              displayName: userId,
                              rsvpStatus: RsvpStatus.pending,
                            ),
                          ],
                        ),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: '/profile_photo_:userId',
                        builder: (context, state) {
                          final userId = state.pathParameters['userId']!;
                          return ProfilePicturePage(userId: userId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
              // Clicking on a user profile
              GoRoute(
                path: '/:userId',
                builder: (context, state) {
                  final extra = state.extra;
                  if (extra is MurmrProfile) {
                    return ProfilePage(profile: extra);
                  }
                  final userId = state.pathParameters['userId']!;
                  return ProfilePage(
                    profile: MurmrProfile(
                      identities: [
                        MurmrIdentity(
                          source: MurmrIdentitySource.matrix,
                          matrixUserId: userId,
                          displayName: userId,
                          rsvpStatus: RsvpStatus.pending,
                        ),
                      ],
                    ),
                  );
                },
                routes: [
                  GoRoute(
                    path: '/profile_photo_:userId',
                    builder: (context, state) {
                      final userId = state.pathParameters['userId']!;
                      return ProfilePicturePage(userId: userId);
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(path: '/home', builder: (context, state) => HomeScreen()),
          GoRoute(
            path: '/settings',
            builder: (context, state) => SettingsScreen(),
            routes: [
              GoRoute(
                path: '/profile_settings',
                builder: (context, state) => ProfileSettingsScreen(),
                routes: [
                  GoRoute(
                    path: '/profile_picture',
                    builder: (context, state) => ProfilePictureScreen(),
                  ),
                ],
              ),
              GoRoute(
                path: '/account_settings',
                builder: (context, state) => AccountSettingsScreen(),
              ),
              GoRoute(
                path: '/notifications_config_settings',
                builder: (context, state) => NotificationsSettingsScreen(),
              ),
              GoRoute(
                path: '/location_settings',
                builder: (context, state) => LocationSettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      // Full-screen event detail — outside the shell so no navbar is shown.
      // Data is passed via GoRouter `extra` as a typed record.
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/event',
        builder: (context, state) {
          final args =
              state.extra!
                  as ({
                    String roomId,
                    MurmrEvent event,
                    bool canEdit,
                    bool hasAccepted,
                  });
          return EventScreen(
            roomId: args.roomId,
            event: args.event,
            canEdit: args.canEdit,
            hasAccepted: args.hasAccepted,
          );
        },
      ),

      GoRoute(
        path: '/login_signup',
        builder: (context, state) => LoginSignupScreen(),
      ),

      GoRoute(
        path: '/onboarding',
        builder: (context, state) => OnboardingFlow(),
      ),
    ],
  );
});
