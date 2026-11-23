import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

/// Returns true only when [matchedLocation] is the root path of a shell branch.
///
/// Used to gate [PageView] physics: horizontal tab-swipe is enabled only at
/// branch roots, preventing gesture conflicts with [CupertinoPage] push routes
/// that sit on top of a branch navigator.
///
/// [matchedLocation] is the full matched location from the router.
bool isBranchRootPath(String matchedLocation) {
  return matchedLocation == '/settings' ||
      matchedLocation == '/home' ||
      matchedLocation == '/contacts';
}

/// A [PageView]-based container for [StatefulShellRoute] branches that enables
/// live-finger-follow horizontal swiping between the Settings, Home, and
/// Contacts tabs.
///
/// [navigationShell] is the [StatefulNavigationShell] provided by go_router's
/// [StatefulShellRoute]. [children] are the branch navigator widgets in branch
/// index order (0 = Settings, 1 = Home, 2 = Contacts).
///
/// Syncs [PageController] ↔ [navigationShell.currentIndex] bidirectionally:
/// - Drag: [onPageChanged] → [navigationShell.goBranch]
/// - Programmatic (nav-bar tap / deep link): [useEffect] animates the page
///   controller to match [navigationShell.currentIndex].
///
/// Wraps each child in [_KeepAliveBranch] so scroll positions are preserved
/// even across non-adjacent branch jumps.
class TabPageView extends HookWidget {
  /// Constructs a [TabPageView].
  const TabPageView({
    required this.navigationShell,
    required this.children,
    super.key,
  });

  /// The stateful navigation shell provided by [StatefulShellRoute].
  final StatefulNavigationShell navigationShell;

  /// Branch navigator widgets, ordered by branch index.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final pageController = usePageController(
      initialPage: navigationShell.currentIndex,
    );

    // Animate the PageView when the branch changes programmatically (e.g. nav-bar tap).
    useEffect(() {
      final target = navigationShell.currentIndex;
      // Only animate if the controller is attached and not already on the target page.
      if (pageController.hasClients &&
          pageController.page?.round() != target) {
        pageController.animateToPage(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
      return null;
    }, [navigationShell.currentIndex]);

    // Disable swipe when a sub-route is pushed on any branch to avoid conflicts
    // with CupertinoPage's native edge-swipe-to-pop. Uses the router's
    // routeInformationProvider to get the full current path, which reflects
    // nested branch routes that GoRouterState.of(context) can't see from here.
    final currentPath =
        GoRouter.of(context).routeInformationProvider.value.uri.path;
    final physics = isBranchRootPath(currentPath)
        ? const BouncingScrollPhysics()
        : const NeverScrollableScrollPhysics();

    return PageView(
      controller: pageController,
      physics: physics,
      onPageChanged: (index) {
        if (index != navigationShell.currentIndex) {
          navigationShell.goBranch(index);
        }
      },
      children: children
          .map((child) => _KeepAliveBranch(child: child))
          .toList(),
    );
  }
}

/// Keeps a branch navigator alive in the [PageView] so scroll state is not
/// lost when the user swipes away or jumps to a non-adjacent tab.
class _KeepAliveBranch extends StatefulWidget {
  const _KeepAliveBranch({required this.child});

  final Widget child;

  @override
  State<_KeepAliveBranch> createState() => _KeepAliveBranchState();
}

class _KeepAliveBranchState extends State<_KeepAliveBranch>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
