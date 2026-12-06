import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A settings row with a leading icon that navigates to [route] on tap.
///
/// [icon] — icon shown before the label.
/// [label] — the row's text.
/// [route] — GoRouter location opened when the row is tapped.
/// [showArrow] — whether to show a trailing chevron.
class IconSettingsRow extends ConsumerWidget {
  /// Icon shown before [label].
  final IconData icon;

  /// The row's text.
  final String label;

  /// GoRouter location opened when the row is tapped.
  final String route;

  /// Whether to show a trailing chevron.
  final bool showArrow;

  /// Creates an [IconSettingsRow].
  const IconSettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.route,
    required this.showArrow,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return shadcn.Button(
      style: shadcn.ButtonVariance.ghost,
      onPressed: () => _goTo(context),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 16),
          Expanded(child: shadcn.Text(label)),
          if (showArrow) const Icon(Icons.chevron_right),
        ],
      ),
    );
  }

  void _goTo(BuildContext context) {
    GoRouter.of(context).go(route);
  }
}

/// A plain settings row that runs [onTap].
///
/// [label] — the row's text.
/// [onTap] — called when the row is tapped.
class BasicSettingsRow extends ConsumerWidget {
  /// The row's text.
  final String label;

  /// Called when the row is tapped.
  final Function() onTap;

  /// Creates a [BasicSettingsRow].
  const BasicSettingsRow({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return shadcn.Button(
      style: shadcn.ButtonVariance.ghost,
      onPressed: onTap,
      child: Align(alignment: Alignment.centerLeft, child: shadcn.Text(label)),
    );
  }
}
