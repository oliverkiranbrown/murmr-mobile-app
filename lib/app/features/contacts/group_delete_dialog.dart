import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Asks the user to confirm deleting a group before it is gone for good.
///
/// [onDelete] — called only if the user taps Delete.
void showDeleteGroupDialog(
  BuildContext context, {
  required VoidCallback onDelete,
}) {
  shadcn.showDialog<void>(
    context: context,
    builder: (ctx) => shadcn.AlertDialog(
      title: const Text('Delete group?'),
      content: const Text(
        'This will remove the group. Your friendships are not affected.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            onDelete();
          },
          child: const Text('Delete', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
}
