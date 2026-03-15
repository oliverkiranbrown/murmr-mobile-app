import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// UI for Bottom Navigation Bar
class ScaffoldWithNavBar extends StatelessWidget {
  /// Construct a [ScaffoldWithNavBar].
  const ScaffoldWithNavBar({required this.child, super.key});

  /// The widget to display in the body of the Scaffold.
  final Widget child;

  // These can be constants since they don't change
  static const NavigationBarAlignment alignment = NavigationBarAlignment.spaceAround;
  static const NavigationLabelType labelType = NavigationLabelType.none;
  static const bool customButtonStyle = true;
  static const bool expanded = true;

  @override
  Widget build(BuildContext context) {
    // Calculate the selected key based on current route
    final selectedKey = _calculateSelectedKey(context);

    return Scaffold(
      footers: [
        const Divider(),
        NavigationBar(
          alignment: alignment,
          labelType: labelType,
          expanded: expanded,
          selectedKey: selectedKey,
          onSelected: (key) => _onItemSelected(key, context),
          children: [
            NavigationItem(
              key: const ValueKey('contacts'),
              label: const Text('Contacts'),
              child: const Icon(BootstrapIcons.people),
            ),
            NavigationItem(
              key: const ValueKey('home'),
              label: const Text('Home'),
              child: const Icon(BootstrapIcons.listNested),
            ),
            NavigationItem(
              key: const ValueKey('settings'),
              label: const Text('Settings'),
              child: const Icon(LucideIcons.settings),
            ),
          ],
        ),
      ],
      child: child,
    );
  }

  // Helper method to build navigation items with custom styling
  // NavigationItem _buildNavigationItem({
  //   required Key key,
  //   required String label,
  //   required IconData icon,
  // }) {
  //   return NavigationItem(
  //     key: key,
  //     style: customButtonStyle
  //         ? const ButtonStyle.muted(density: ButtonDensity.icon)
  //         : null,
  //     selectedStyle: customButtonStyle
  //         ? const ButtonStyle.fixed(density: ButtonDensity.icon)
  //         : null,
  //     label: Text(label),
  //     child: Icon(icon),
  //   );
  // }

  // Calculate which key should be selected based on the current route
  static Key _calculateSelectedKey(BuildContext context) {
    final String location = GoRouterState.of(context).uri.path;
    
    if (location.startsWith('/contacts')) {
      return const ValueKey('contacts');
    }
    if (location.startsWith('/home')) {
      return const ValueKey('home');
    }
    if (location.startsWith('/settings')) {
      return const ValueKey('settings');
    }
    
    // Default to home
    return const ValueKey('home');
  }

  // Handle navigation when an item is selected
  void _onItemSelected(Key? key, BuildContext context) {
    if (key == null) return;
    
    // Convert the key to a string path for navigation
    // Since we're using ValueKey with string values
    if (key is ValueKey<String>) {
      final String route = key.value;
      switch (route) {
        case 'contacts':
          GoRouter.of(context).go('/contacts');
          break;
        case 'home':
          GoRouter.of(context).go('/home');
          break;
        case 'settings':
          GoRouter.of(context).go('/settings');
          break;
      }
    }
  }
}