part of 'router_provider.dart';

// The Contacts branch of the tab shell, plus the profile page every
// `:userId` route resolves to.

/// The Contacts branch: the contacts list, search, friend requests and the
/// profile pages reachable from either.
StatefulShellBranch contactsBranch() {
  // Branch 2 — Contacts
  return StatefulShellBranch(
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
                pageBuilder: (context, state) =>
                    CupertinoPage(child: profilePageFor(state)),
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
                pageBuilder: (context, state) =>
                    CupertinoPage(child: profilePageFor(state)),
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
            pageBuilder: (context, state) =>
                CupertinoPage(child: profilePageFor(state)),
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
  );
}

/// The profile page for a `:userId` route path segment.
///
/// Prefers the [MurmrProfile] passed as `extra` — the list already has the full
/// merged profile — and otherwise synthesises a minimal Matrix identity from the
/// path segment, which is all a deep link can know.
ProfilePage profilePageFor(GoRouterState state) {
  final extra = state.extra;
  if (extra is MurmrProfile) return ProfilePage(profile: extra);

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
}
