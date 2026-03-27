import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/nominatim_provider.dart';
import 'package:hudl_mobile_app/ui/components/static_map_tile.dart';
import 'package:hudl_mobile_app/utils/maps_launcher.dart';
import 'package:hudl_mobile_app/utils/murmr_location.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A search-and-select picker for the user's home area.
///
/// Functionally similar to [LocationPicker] but filters Nominatim results to
/// broad administrative area types (cities, towns, villages, suburbs, etc.)
/// via [homeAreaSearchProvider]. No map preview is shown — only a search field
/// and a results dropdown.
///
/// When [value] is non-null the selected area name is displayed in the field.
/// A "✕ clear area" link lets the user remove the current selection, calling
/// `onChanged(null)`.
class HomeAreaPicker extends HookConsumerWidget {
  /// The currently selected home area, or `null` if none has been chosen.
  final MurmrLocation? value;

  /// Called when the user selects a result or clears the current selection.
  ///
  /// Receives `null` when the user taps the clear link.
  final void Function(MurmrLocation?) onChanged;

  /// Creates a [HomeAreaPicker].
  ///
  /// [value] — pre-selected area to display (may be null).
  /// [onChanged] — callback invoked with the new selection or null on clear.
  const HomeAreaPicker({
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

    final searchState = ref.watch(homeAreaSearchProvider);
    final results = searchState.value ?? [];
    final isSearching = searchState.isLoading;

    final showDropdown = useState(false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- Search field with inline clear button when a value is selected
        Row(
          children: [
            const Icon(Icons.location_city, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: shadcn.TextField(
                controller: controller,
                placeholder: const Text('Search for your area'),
                onChanged: (query) {
                  showDropdown.value = query.isNotEmpty;
                  ref.read(homeAreaSearchProvider.notifier).search(query);
                },
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 4),
              shadcn.IconButton(
                variance: shadcn.ButtonVariance.ghost,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  onChanged(null);
                  controller.clear();
                  showDropdown.value = false;
                  ref.read(homeAreaSearchProvider.notifier).search('');
                },
              ),
            ],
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
                      // Clear the search results once a selection is made.
                      ref.read(homeAreaSearchProvider.notifier).search('');
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 16),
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
        // --- Map preview (zoomed out to city/district level)
        if (value != null) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => launchMapsForLocation(value!),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: StaticMapTile(lat: value!.lat, lng: value!.lng, zoom: 11),
            ),
          ),
        ],
      ],
    );
  }
}
