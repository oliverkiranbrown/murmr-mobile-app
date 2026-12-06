import 'package:flutter/material.dart';
import 'package:murmr_mobile_app/shared/maps_launcher.dart';
import 'package:murmr_mobile_app/shared/models/murmr_location.dart';
import 'package:murmr_mobile_app/shared/ui/static_map_tile.dart';

/// The dropdown of matching administrative areas shown while the user types.
///
/// Purely presentational: the parent owns the controller, the visibility flag
/// and the search provider, so this only reports which [MurmrLocation] was
/// tapped.
class HomeAreaResultsDropdown extends StatelessWidget {
  /// The matches to list, in provider order.
  final List<MurmrLocation> results;

  /// Called with the tapped result.
  final ValueChanged<MurmrLocation> onSelected;

  /// Creates a [HomeAreaResultsDropdown].
  ///
  /// [results] — the current matches.
  /// [onSelected] — invoked with the tapped match.
  const HomeAreaResultsDropdown({
    super.key,
    required this.results,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
              onTap: () => onSelected(results[i]),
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
    );
  }
}

/// A styled preview of the selected area, matching the event screen's location
/// card: name, full display name, and a tappable static map.
class HomeAreaMapCard extends StatelessWidget {
  /// The selected area to preview.
  final MurmrLocation location;

  /// Creates a [HomeAreaMapCard].
  ///
  /// [location] — the selected area.
  const HomeAreaMapCard({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFDEDCE), // soft-peach-100
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFBDA9D)), // soft-peach-200
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            location.shortName,
            style: const TextStyle(
              color: Color(0xFF18191B),
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            location.displayName,
            style: const TextStyle(color: Color(0xFF797D86), fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => launchMapsForLocation(location),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: StaticMapTile(
                    lat: location.lat,
                    lng: location.lng,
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
    );
  }
}
