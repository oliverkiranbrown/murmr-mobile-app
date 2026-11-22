import 'dart:math';

import 'package:flutter/widgets.dart';

// ---------------------------------------------------------------------------
// Tile math helpers
// ---------------------------------------------------------------------------

/// Converts a longitude in decimal degrees to the integer tile X index at
/// [zoom] level.
///
/// [lon] — longitude in decimal degrees (-180..180).
/// [zoom] — OSM zoom level.
int _lon2tileX(double lon, int zoom) =>
    ((lon + 180) / 360 * (1 << zoom)).floor();

/// Converts a latitude in decimal degrees to the integer tile Y index at
/// [zoom] level using the Web Mercator projection.
///
/// [lat] — latitude in decimal degrees (-85.05..85.05).
/// [zoom] — OSM zoom level.
int _lat2tileY(double lat, int zoom) {
  final latRad = lat * pi / 180;
  return ((1 - log(tan(latRad) + 1 / cos(latRad)) / pi) / 2 * (1 << zoom))
      .floor();
}

/// Returns the fractional tile X position (including sub-tile offset) for
/// [lon] at [zoom], used to compute the pixel-precise pin position.
///
/// [lon] — longitude in decimal degrees.
/// [zoom] — OSM zoom level.
double _tileXFrac(double lon, int zoom) => (lon + 180) / 360 * (1 << zoom);

/// Returns the fractional tile Y position (including sub-tile offset) for
/// [lat] at [zoom], used to compute the pixel-precise pin position.
///
/// [lat] — latitude in decimal degrees.
/// [zoom] — OSM zoom level.
double _tileYFrac(double lat, int zoom) {
  final latRad = lat * pi / 180;
  return (1 - log(tan(latRad) + 1 / cos(latRad)) / pi) / 2 * (1 << zoom);
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

/// A non-interactive static map centred on a given latitude/longitude.
///
/// Renders a 3×3 grid of CartoDB Voyager tile images (zoom 15) and crops it
/// to [width × height], translating the grid so that the map pin is centred
/// within the widget. A circular brand-orange pin is overlaid at the centre,
/// and a radial vignette blends the map edges into the surrounding surface.
///
/// The `@2x.png` tile variant is requested so the map looks sharp on
/// high-DPI (retina) displays. Each tile occupies 256 logical pixels even
/// though the underlying image is 512×512 px.
///
/// Example usage:
/// ```dart
/// StaticMapTile(lat: 51.505, lng: -0.09, height: 160)
/// ```
class StaticMapTile extends StatelessWidget {
  /// WGS-84 latitude of the point to centre the map on.
  final double lat;

  /// WGS-84 longitude of the point to centre the map on.
  final double lng;

  /// Display height of the widget in logical pixels. Defaults to 140.
  final double height;

  /// OSM zoom level controlling how much of the map is visible.
  ///
  /// Higher values show more detail (zoom 15 = street level).
  /// Lower values show a broader area (zoom 11 ≈ city/district level).
  /// Defaults to 15.
  final int zoom;

  /// Creates a [StaticMapTile] centred on ([lat], [lng]).
  ///
  /// [lat] — WGS-84 latitude.
  /// [lng] — WGS-84 longitude.
  /// [height] — widget height in logical pixels (default 140).
  /// [zoom] — OSM zoom level (default 15 = street level; use ~11 for broad areas).
  const StaticMapTile({
    super.key,
    required this.lat,
    required this.lng,
    this.height = 140,
    this.zoom = 15,
  });

  /// Builds the CartoDB Voyager retina tile URL for tile ([x], [y]) at [zoom].
  ///
  /// Voyager uses warm beige roads and coloured POI labels — more visually
  /// characterful than Positron (light_all) while remaining clean and modern.
  String _tileUrl(int x, int y, int zoom) =>
      'https://a.basemaps.cartocdn.com/rastertiles/voyager/$zoom/$x/$y@2x.png';

  @override
  Widget build(BuildContext context) {
    const tileSize = 256.0; // logical pixels per tile
    const gridSize = tileSize * 3; // 768 × 768 logical px for the 3×3 grid

    // App background colour — used for the placeholder and vignette tint.
    const background = Color(0xFFFEF6E7); // soft-peach-50
    // Brand accent — used for the location pin dot.
    const pinColour = Color(0xFFE48A1B); // sandy-clay-500

    final tx = _lon2tileX(lng, zoom);
    final ty = _lat2tileY(lat, zoom);

    final fracX = _tileXFrac(lng, zoom);
    final fracY = _tileYFrac(lat, zoom);

    // Pixel position of the pin within the 768×768 grid.
    final pinX = (fracX - (tx - 1)) * tileSize;
    final pinY = (fracY - (ty - 1)) * tileSize;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        // Translation needed to centre the pin inside the visible crop area.
        final dx = width / 2 - pinX;
        final dy = height / 2 - pinY;

        return ClipRect(
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                // ── Tile grid ────────────────────────────────────────────────
                OverflowBox(
                  maxWidth: gridSize,
                  maxHeight: gridSize,
                  alignment: Alignment.topLeft,
                  child: Transform.translate(
                    offset: Offset(dx, dy),
                    child: SizedBox(
                      width: gridSize,
                      height: gridSize,
                      child: Column(
                        children: [
                          for (int row = ty - 1; row <= ty + 1; row++)
                            Row(
                              children: [
                                for (int col = tx - 1; col <= tx + 1; col++)
                                  Image.network(
                                    _tileUrl(col, row, zoom),
                                    width: tileSize,
                                    height: tileSize,
                                    fit: BoxFit.cover,
                                    frameBuilder: (ctx, child, frame, _) =>
                                        frame == null
                                        ? Container(
                                            width: tileSize,
                                            height: tileSize,
                                            color: background,
                                          )
                                        : child,
                                    errorBuilder: (ctx, err, st) => Container(
                                      width: tileSize,
                                      height: tileSize,
                                      color: background,
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Edge vignette ─────────────────────────────────────────────
                // Soft radial fade from transparent centre to the app background
                // colour at the edges — blends the map into surrounding cards.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 0.85,
                        colors: [
                          background.withValues(alpha: 0.0),
                          background.withValues(alpha: 0.45),
                        ],
                        stops: const [0.55, 1.0],
                      ),
                    ),
                  ),
                ),

                // ── Location pin ──────────────────────────────────────────────
                // Circular dot in brand orange with a white ring and drop shadow.
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: pinColour,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFFFFFF),
                        width: 2.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
