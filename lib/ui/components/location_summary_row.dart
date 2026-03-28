import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/event_provider.dart';
import 'package:hudl_mobile_app/ui/components/frosted_card.dart';
import 'package:hudl_mobile_app/ui/components/location_picker.dart';
import 'package:hudl_mobile_app/utils/murmr_location.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A compact, tappable frosted-glass row that shows the event's selected
/// location.
///
/// Displays a pin icon and either the first segment of the location's display
/// name (the part before the first comma) or an "Add location" placeholder
/// when no location has been selected.
///
/// Tapping opens a dialog containing the full [LocationPicker]. Committing a
/// selection updates [eventDraftProvider] via its notifier.
///
/// Writes the selected [MurmrLocation] (or `null` on clear) to
/// [eventDraftProvider] whenever the user picks or clears a location within
/// the dialog.
class LocationSummaryRow extends ConsumerWidget {
  /// Creates a [LocationSummaryRow].
  const LocationSummaryRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(eventDraftProvider).location;
    final notifier = ref.read(eventDraftProvider.notifier);

    // Short name: first comma-separated segment, trimmed.
    final shortName = location?.displayName.split(',').first.trim();

    return GestureDetector(
      onTap: () => _openDialog(context, location, notifier.setLocation),
      child: FrostedCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(
              Icons.location_on,
              size: 18,
              color: Colors.white.withValues(alpha: 0.8),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                shortName ?? 'Add location',
                style: TextStyle(
                  fontSize: 14,
                  color: shortName == null
                      ? Colors.white.withValues(alpha: 0.45)
                      : Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  void _openDialog(
    BuildContext context,
    MurmrLocation? currentLocation,
    void Function(MurmrLocation?) onChanged,
  ) {
    shadcn.showDialog(
      context: context,
      builder: (_) => _LocationDialog(
        initialLocation: currentLocation,
        onChanged: onChanged,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialog
// ---------------------------------------------------------------------------

/// Modal dialog containing the full [LocationPicker].
///
/// Manages a local copy of the selected location. Any selection or clear
/// action within [LocationPicker] is immediately forwarded to [onChanged] so
/// the event draft stays in sync even if the user dismisses the dialog via
/// the system back gesture.
///
/// [initialLocation] — the currently selected location (may be `null`).
/// [onChanged] — called with the new [MurmrLocation] on selection, or `null`
///   when the user clears the location.
class _LocationDialog extends HookWidget {
  const _LocationDialog({
    required this.initialLocation,
    required this.onChanged,
  });

  final MurmrLocation? initialLocation;
  final void Function(MurmrLocation?) onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = useState(initialLocation);

    return shadcn.AlertDialog(
      title: const shadcn.Text('Location'),
      content: shadcn.ShadcnUI(
        child: SizedBox(
          width: double.maxFinite,
          child: LocationPicker(
            value: selected.value,
            onChanged: (loc) {
              selected.value = loc;
              onChanged(loc);
            },
          ),
        ),
      ),
      actions: [
        shadcn.Button(
          style: const shadcn.ButtonStyle(
            variance: shadcn.ButtonVariance.primary,
            size: shadcn.ButtonSize.normal,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
