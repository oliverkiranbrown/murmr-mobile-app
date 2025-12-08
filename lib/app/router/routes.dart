import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import '../../ui/components/navbar.dart';
import '../features/home/home_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/contacts/contacts.dart';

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
final GoRouter router = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/home',
  debugLogDiagnostics: true,
  routes: <RouteBase>[
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (BuildContext context, GoRouterState state, Widget child) {
        return ScaffoldWithtNavBar(child: child);
      },
      routes: <RouteBase>[

        /// The first screen to display in the bottom navigation bar.
        GoRoute(
          path: '/contacts',
          builder: (BuildContext context, GoRouterState state) {
            return ContactsScreen();
          },
        ),

        /// The second screen to display in the bottom navigation bar.
        GoRoute(
          path: '/home',
          builder: (BuildContext context, GoRouterState state) {
            return HomeScreen();
          },
          // routes: <RouteBase>[
          //   // inner page navigtion inside of home
          //   GoRoute(
          //     path: 'day_view',
          //     builder: (BuildContext context, GoRouterState state) {
          //       return DayScreen();
          //     }
          //   ) 
          // ]
        ),

        /// Third item in nav bar
        GoRoute(
          path: '/settings',
          builder: (BuildContext context, GoRouterState state) {
            return SettingsScreen();
          },
        )

      ]
    )
  ]
);

