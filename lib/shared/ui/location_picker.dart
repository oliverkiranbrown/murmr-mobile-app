import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/shared/maps_launcher.dart';
import 'package:murmr_mobile_app/shared/models/murmr_location.dart';
import 'package:murmr_mobile_app/shared/providers/nominatim_provider.dart';
import 'package:murmr_mobile_app/shared/ui/static_map_tile.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A search-and-select location picker backed by Nominatim.
///
/// Shows a search row (pin icon + [shadcn.TextField]). As the user types,
/// [eventLocationSearchProvider] is queried and results are displayed in a
/// dropdown card below the field. Selecting a result calls [onChanged] with
/// the chosen [MurmrLocation] and collapses the dropdown.
///
/// When [value] is non-null the location name is shown in the text field and a
/// tappable [StaticMapTile] preview appears beneath it. Tapping the map opens
/// the location in the platform's maps app via [launchMapsForLocation].
///
/// A "✕ clear location" link is shown whenever [value] is non-null; tapping it
/// calls `onChanged(null)`.
class LocationPicker extends HookConsumerWidget {
  /// The currently selected location, or `null` if none has been chosen.
  final MurmrLocation? value;

  /// Called when the user selects a result or clears the current selection.
  ///
  /// Receives `null` when the user taps the clear link.
  final void Function(MurmrLocation?) onChanged;

  /// Creates a [LocationPicker].
  ///
  /// [value] — pre-selected location to display (may be null).
  /// [onChanged] — callback invoked with the new selection or null on clear.
  const LocationPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController(text: value?.displayName ?? '');

    // Keep the text field in sync when value changes externally.
    useEffect(() {
      controller.text = value?.displayName ?? '';
      return null;
    }, [value]);

    final searchState = ref.watch(eventLocationSearchProvider);
    // AsyncValue.value is null while loading or on error; use [] as default.
    final results = searchState.value ?? [];
    final isSearching = searchState.isLoading;

    // Whether the dropdown results panel is currently open.
    final showDropdown = useState(false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- Search field with pin icon prefix
        Row(
          children: [
            const Icon(Icons.location_on, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: shadcn.TextField(
                controller: controller,
                placeholder: const Text('Event location'),
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.search,
                onChanged: (query) {
                  showDropdown.value = query.isNotEmpty;
                  ref.read(eventLocationSearchProvider.notifier).search(query);
                },
              ),
            ),
          ],
        ),

        // --- Loading indicator
        if (isSearching) ...[
          const SizedBox(height: 8),
          const Center(child: CircularProgressIndicator()),
        ],

        // --- Dropdown results
        if (showDropdown.value && results.isNotEmpty) ...[
          const SizedBox(height: 4),
          shadcn.Card(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final result in results)
                  InkWell(
                    onTap: () {
                      onChanged(result);
                      showDropdown.value = false;
                      controller.text = result.displayName;
                      FocusScope.of(context).unfocus();
                      ref.read(eventLocationSearchProvider.notifier).search('');
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              result.displayName,
                              style: const TextStyle(fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],

        // --- Map preview + clear link (only when a location is selected)
        if (value != null) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => launchMapsForLocation(value!),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: StaticMapTile(lat: value!.lat, lng: value!.lng),
            ),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () {
              onChanged(null);
              controller.clear();
              showDropdown.value = false;
              ref.read(eventLocationSearchProvider.notifier).search('');
            },
            child: const Text(
              '✕ clear location',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ],
    );
  }
}
