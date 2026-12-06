import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/matrix/matrix_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A labelled settings row: a caption above a card button showing [data].
///
/// When [sheet] is non-null the button opens it as a bottom sheet, which is how
/// the screen edits a field; a null [sheet] makes the row read-only (used for
/// values that cannot be changed here, e.g. the Matrix user ID).
class ProfileFieldTile extends StatelessWidget {
  /// Caption shown above the row.
  final String label;

  /// The current value, shown in the row.
  final String data;

  /// Content to present as a bottom sheet when the row is tapped, or null to
  /// make the row inert.
  final Widget? sheet;

  /// Creates a [ProfileFieldTile].
  ///
  /// [label] — caption above the row.
  /// [data] — the current value.
  /// [sheet] — the editor to open on tap, or null.
  const ProfileFieldTile({
    super.key,
    required this.label,
    required this.data,
    this.sheet,
  });

  @override
  Widget build(BuildContext context) {
    return shadcn.ShadcnUI(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(width: 16),
              Text(label, style: TextStyle(color: Colors.grey)).bold.small,
            ],
          ),
          SizedBox(height: 8),

          // card button
          shadcn.Button(
            style: shadcn.ButtonVariance.card,
            onPressed: () {
              // A field promoted to a local so it can be narrowed: `sheet` is a
              // field, and field promotion does not apply here.
              final content = sheet;
              if (content == null) return;
              shadcn.openSheet(
                context: context,
                builder: (context) => content,
                position: shadcn.OverlayPosition.bottom,
              );
            },
            child: Row(
              children: [
                Expanded(child: Text(data, overflow: TextOverflow.ellipsis)),

                // Right Arrow
                shadcn.Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet for changing the user's Matrix display name.
///
/// Rejects an empty name, and caps the length so a long name cannot break the
/// layout it is rendered into.
class DisplayNameSheet extends ConsumerWidget {
  /// The name the field is seeded with.
  final String initialValue;

  /// Creates a [DisplayNameSheet].
  ///
  /// [initialValue] — the current display name.
  const DisplayNameSheet({super.key, required this.initialValue});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: initialValue);

    /// Avoid a display name that will break screen
    const int maxDisplayNameLength = 15;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsetsGeometry.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Top bar ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  shadcn.Button.text(
                    onPressed: () => shadcn.closeSheet(context),
                    child: Text('Cancel'),
                  ),
                  Spacer(),
                  Text('Name').h4,
                  Spacer(),
                  shadcn.Button.text(
                    onPressed: () async {
                      // logic for updating state based on controller value
                      final value = controller.text.trim();
                      if (value.isEmpty ||
                          value.length > maxDisplayNameLength) {
                        return;
                      }

                      // Update state via riverpod notifier
                      await ref
                          .read(userDisplayNameProvider.notifier)
                          .set(value);

                      if (!context.mounted) return;
                      await shadcn.closeSheet(context);
                    },

                    /// TODO: change faded out or not based on if values diff
                    child: Text('Save'),
                  ),
                ],
              ),

              SizedBox(height: 32),

              // --- Input ---
              shadcn.TextField(
                controller: controller,
                placeholder: Text('Enter your display name'),
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(maxDisplayNameLength),
                ],
              ),

              SizedBox(height: 32),

              // --- Background text
              Padding(
                padding: EdgeInsetsGeometry.all(16),
                child: Text(
                  'This is the name other users will see',
                  style: TextStyle(fontSize: 16),
                ).muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
