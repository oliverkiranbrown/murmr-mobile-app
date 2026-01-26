import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/app/features/auth/auth_provider.dart';
import 'package:hudl_mobile_app/app/router/router_refresh_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import '../../ui/components/navbar.dart';
import '../features/home/home_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/contacts/contacts_screen.dart';
import '../features/auth/login_signup.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'shell',
);

/// GoRouter for app
/// 
/// Copied [this](https://github.com/flutter/packages/blob/main/packages/go_router/example/lib/shell_route.dart#L33) example
/// from the docs to build.
// final GoRouter router = GoRouter(
//   navigatorKey: _rootNavigatorKey,
//   initialLocation: '/home',
//   debugLogDiagnostics: true,
//   routes: <RouteBase>[

//     /// Main NavBar
//     ShellRoute(
//       navigatorKey: _shellNavigatorKey,
//       builder: (BuildContext context, GoRouterState state, Widget child) {
//         return ScaffoldWithtNavBar(child: child);
//       },
//       routes: <RouteBase>[

//         /// The first screen to display in the bottom navigation bar.
//         GoRoute(
//           path: '/contacts',
//           builder: (BuildContext context, GoRouterState state) {
//             return ContactsScreen();
//           },
//         ),

//         /// The second screen to display in the bottom navigation bar.
//         GoRoute(
//           path: '/home',
//           builder: (BuildContext context, GoRouterState state) {
//             return HomeScreen();
//           },
//         ),

//         /// Third item in nav bar
//         GoRoute(
//           path: '/settings',
//           builder: (BuildContext context, GoRouterState state) {
//             return SettingsScreen();
//           },
//         )
//       ],
//     ),
//     /// Log out route
//     GoRoute(
//       path: '/login_signup',
//       builder: (BuildContext context, GoRouterState state) {
//         return LoginSignupScreen();
//       },
//     )
//   ]
// );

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
        builder: (context, state, child) => ScaffoldWithtNavBar(child: child),
        routes: [
          GoRoute(path: '/contacts', builder:(context, state) => ContactsScreen()),
          GoRoute(path: '/home', builder: (context, state) => HomeScreen()),
          GoRoute(path: '/settings', builder: (context, state) => SettingsScreen())
        ],
      ),

      GoRoute(path: '/login_signup', builder: (context, state) => LoginSignupScreen())
    ]
  );
});