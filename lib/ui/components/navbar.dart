import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// UI for Bottom Navigation Bar
/// 
/// Copied [this](https://sunarya-thito.github.io/shadcn_flutter/#/components/navigation_bar) example 
/// to build. 
class ScaffoldWithtNavBar extends StatelessWidget {
  /// Construct a [ScaffoldWithNavBar].
  const ScaffoldWithtNavBar({required this.child, super.key});

  /// The widget to display in the body of the Scaffold.
  /// In this sample, it is a Navigator.
  final Widget child;
  final int selected = 0;
  final NavigationBarAlignment alignment = NavigationBarAlignment.spaceAround;
  final bool expands = true;
  final NavigationLabelType labelType = NavigationLabelType.none;
  final bool customButtonStyle = true;
  final bool expanded = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(  
      footers: [
        const Divider(),
        NavigationBar(
          alignment: alignment,
          labelType: labelType,
          expanded: expanded,
          expands: expands,
          index: _calculateSelectedIndex(context),
          onSelected: (int idx) => {
            _onItemSelected(idx, context)
          },
          
          children: [
            buildButton('Contacts', BootstrapIcons.people),
            buildButton('Home', BootstrapIcons.listNested),
            buildButton('Settings', LucideIcons.settings),
          ]
        ),
      ],
      child: child
    );
  }

  NavigationItem buildButton(String label, IconData icon) {
    return NavigationItem(
      style: customButtonStyle
          ? const ButtonStyle.muted(density: ButtonDensity.icon)
          : null,
      selectedStyle: customButtonStyle
          ? const ButtonStyle.fixed(density: ButtonDensity.icon)
          : null,
      label: Text(label),
      child: Icon(icon),
    );
  }

  static int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/contacts')) {
      return 0;
    }
    if (location.startsWith('/home')) {
      return 1;
    }
    if (location.startsWith('/settings')) {
      return 2;
    }
    return 0;
  }

  void _onItemSelected(int index, BuildContext context) {
    switch (index) {
      case 0:
        GoRouter.of(context).go('/contacts');
      case 1:
        GoRouter.of(context).go('/home');
      case 2:
        GoRouter.of(context).go('/settings');
    }
  }
}