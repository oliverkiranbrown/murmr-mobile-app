import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Shows a confirmation dialog with a title, description, and confirm/cancel
/// buttons.
///
/// [onConfirm] is called after the dialog is dismissed when the user taps the
/// confirm button. [onCancel] is called after the dialog is dismissed when the
/// user taps the cancel button; if omitted, cancel simply closes the dialog.
/// Set [isDestructive] to false to render the confirm button as a primary
/// action rather than a destructive one.
Future<void> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String description,
  required VoidCallback onConfirm,
  VoidCallback? onCancel,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool isDestructive = true,
}) {
  return shadcn.showDialog(
    context: context,
    builder: (_) => ConfirmDialog(
      title: title,
      description: description,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      onConfirm: onConfirm,
      onCancel: onCancel,
      isDestructive: isDestructive,
    ),
  );
}

/// Reusable widget for a popup dialogue
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.description,
    required this.onConfirm,
    this.onCancel,
    this.confirmLabel = 'Confirm',
    this.cancelLabel = 'Cancel',
    this.isDestructive = true,
  });

  final String title;
  final String description;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback onConfirm;

  /// Called after the dialog closes when the user taps cancel. If null, cancel
  /// just dismisses the dialog.
  final VoidCallback? onCancel;

  /// When false, the confirm button uses primary styling instead of destructive.
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return shadcn.AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(description), const SizedBox(height: 16)],
      ),
      actions: [
        shadcn.GhostButton(
          child: Text(cancelLabel),
          onPressed: () {
            Navigator.of(context).pop();
            onCancel?.call();
          },
        ),
        if (isDestructive)
          shadcn.DestructiveButton(
            child: Text(confirmLabel),
            onPressed: () {
              Navigator.of(context).pop();
              onConfirm();
            },
          )
        else
          shadcn.Button(
            style: const shadcn.ButtonStyle(
              variance: shadcn.ButtonVariance.primary,
            ),
            child: Text(confirmLabel),
            onPressed: () {
              Navigator.of(context).pop();
              onConfirm();
            },
          ),
      ],
    );
  }
}
