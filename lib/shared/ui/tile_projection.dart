import 'dart:math';

// ---------------------------------------------------------------------------
// Tile math helpers
// ---------------------------------------------------------------------------

/// Converts a longitude in decimal degrees to the integer tile X index at
/// [zoom] level.
///
/// [lon] — longitude in decimal degrees (-180..180).
/// [zoom] — OSM zoom level.
int lonToTileX(double lon, int zoom) =>
    ((lon + 180) / 360 * (1 << zoom)).floor();

/// Converts a latitude in decimal degrees to the integer tile Y index at
/// [zoom] level using the Web Mercator projection.
///
/// [lat] — latitude in decimal degrees (-85.05..85.05).
/// [zoom] — OSM zoom level.
int latToTileY(double lat, int zoom) {
  final latRad = lat * pi / 180;
  return ((1 - log(tan(latRad) + 1 / cos(latRad)) / pi) / 2 * (1 << zoom))
      .floor();
}

/// Returns the fractional tile X position (including sub-tile offset) for
/// [lon] at [zoom], used to compute the pixel-precise pin position.
///
/// [lon] — longitude in decimal degrees.
/// [zoom] — OSM zoom level.
double tileXFraction(double lon, int zoom) => (lon + 180) / 360 * (1 << zoom);

/// Returns the fractional tile Y position (including sub-tile offset) for
/// [lat] at [zoom], used to compute the pixel-precise pin position.
///
/// [lat] — latitude in decimal degrees.
/// [zoom] — OSM zoom level.
double tileYFraction(double lat, int zoom) {
  final latRad = lat * pi / 180;
  return (1 - log(tan(latRad) + 1 / cos(latRad)) / pi) / 2 * (1 << zoom);
}
