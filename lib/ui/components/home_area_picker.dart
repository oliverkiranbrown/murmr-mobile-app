import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/providers/nominatim_provider.dart';
import 'package:murmr_mobile_app/ui/components/static_map_tile.dart';
import 'package:murmr_mobile_app/utils/maps_launcher.dart';
import 'package:murmr_mobile_app/utils/murmr_location.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// A search-and-select picker for the user's home area.
///
/// Functionally similar to [LocationPicker] but filters Nominatim results to
/// broad administrative area types (cities, towns, villages, suburbs, etc.)
/// via [homeAreaSearchProvider]. No map preview is shown — only a search field
/// and a results dropdown.
///
/// When [value] is non-null the selected area name is displayed in the field
/// and a styled map preview card is shown below, matching the event screen's
/// location card design. A clear button lets the user remove the selection,
/// calling `onChanged(null)`.
class HomeAreaPicker extends HookConsumerWidget {
  /// The currently selected home area, or `null` if none has been chosen.
  final MurmrLocation? value;

  /// Called when the user selects a result or clears the current selection.
  ///
  /// Receives `null` when the user taps the clear button.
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
            const Icon(Icons.search, size: 18, color: Color(0xFF797D86)),
            const SizedBox(width: 8),
            Expanded(
              child: shadcn.TextField(
                controller: controller,
                placeholder: const Text('Search for a city, town or district'),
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
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFBDA9D)),
            ),
            child: Column(
              children: [
                for (int i = 0; i < results.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: Color(0xFFFBDA9D)),
                  InkWell(
                    onTap: () {
                      onChanged(results[i]);
                      showDropdown.value = false;
                      controller.text = results[i].displayName;
                      // Clear the search results once a selection is made.
                      ref.read(homeAreaSearchProvider.notifier).search('');
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 16,
                            color: Color(0xFF797D86),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              results[i].displayName,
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
              ],
            ),
          ),
        ],

        // --- Map preview card — styled to match the event screen location card
        if (value != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFFDEDCE), // soft-peach-100
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFBDA9D),
              ), // soft-peach-200
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value!.displayName.split(',').first.trim(),
                  style: const TextStyle(
                    color: Color(0xFF18191B),
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value!.displayName,
                  style: const TextStyle(
                    color: Color(0xFF797D86),
                    fontSize: 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => launchMapsForLocation(value!),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: StaticMapTile(
                          lat: value!.lat,
                          lng: value!.lng,
                          zoom: 11,
                          height: 160,
                        ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.open_in_new,
                                size: 12,
                                color: Color(0xFF49505A),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Open in Maps',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF49505A),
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
            ),
          ),
        ],
      ],
    );
  }
}
