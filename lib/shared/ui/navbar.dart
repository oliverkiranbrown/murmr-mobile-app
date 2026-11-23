import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Shell scaffold that hosts the bottom navigation bar and the swipeable
/// [TabPageView] for the Settings, Home, and Contacts branches.
///
/// [navigationShell] is provided by go_router's [StatefulShellRoute.builder]
/// and drives both the selected nav-bar item and the [PageView] page.
class ScaffoldWithNavBar extends StatelessWidget {
  /// Constructs a [ScaffoldWithNavBar].
  const ScaffoldWithNavBar({required this.navigationShell, super.key});

  /// The stateful navigation shell from [StatefulShellRoute].
  final StatefulNavigationShell navigationShell;

  static const NavigationBarAlignment _alignment =
      NavigationBarAlignment.spaceAround;
  static const NavigationLabelType _labelType = NavigationLabelType.none;
  static const bool _expanded = true;

  /// Maps branch index (0 = Settings, 1 = Home, 2 = Contacts) to a [ValueKey].
  static const List<ValueKey<String>> _itemKeys = [
    ValueKey('settings'),
    ValueKey('home'),
    ValueKey('contacts'),
  ];

  @override
  Widget build(BuildContext context) {
    final selectedKey = _itemKeys[navigationShell.currentIndex];

    return Scaffold(
      footers: [
        const Divider(),
        NavigationBar(
          alignment: _alignment,
          labelType: _labelType,
          expanded: _expanded,
          selectedKey: selectedKey,
          onSelected: (key) => _onItemSelected(key),
          children: [
            NavigationItem(
              key: const ValueKey('settings'),
              label: const Text('Settings'),
              child: const Icon(LucideIcons.settings),
            ),
            NavigationItem(
              key: const ValueKey('home'),
              label: const Text('Home'),
              child: const Icon(BootstrapIcons.listNested),
            ),
            NavigationItem(
              key: const ValueKey('contacts'),
              label: const Text('Contacts'),
              child: const Icon(BootstrapIcons.people),
            ),
          ],
        ),
      ],
      // go_router renders the navigatorContainerBuilder output (TabPageView)
      // here when StatefulShellRoute's navigatorContainerBuilder is set.
      child: navigationShell,
    );
  }

  void _onItemSelected(Key? key) {
    if (key is! ValueKey<String>) return;
    final index = _itemKeys.indexWhere((k) => k.value == key.value);
    if (index != -1) {
      navigationShell.goBranch(
        index,
        // Return to root of branch if already on it (Instagram-style tap behaviour).
        initialLocation: index == navigationShell.currentIndex,
      );
    }
  }
}
