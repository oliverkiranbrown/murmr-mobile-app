/// A lightweight model representing a geographic location selected by the user.
///
/// Instances are sourced from Nominatim search results and stored as JSON in
/// Matrix state events (event metadata) or Matrix account data (home area).
class MurmrLocation {
  /// Human-readable place name (e.g. "The Anchor, Southwark, London").
  final String displayName;

  /// WGS-84 latitude in decimal degrees.
  final double lat;

  /// WGS-84 longitude in decimal degrees.
  final double lng;

  /// OpenStreetMap place identifier used for deduplication.
  ///
  /// Null when the location was not sourced from a Nominatim result.
  final String? osmId;

  /// Creates a [MurmrLocation] with the given coordinates and display name.
  ///
  /// [displayName] — human-readable label shown in the UI.
  /// [lat] — WGS-84 latitude.
  /// [lng] — WGS-84 longitude.
  /// [osmId] — optional OSM place ID used for deduplication.
  const MurmrLocation({
    required this.displayName,
    required this.lat,
    required this.lng,
    this.osmId,
  });

  /// Serialises this location to a JSON-compatible map for storage in Matrix
  /// state events or account data.
  ///
  /// `lat` and `lng` are stored as strings because the Matrix spec forbids
  /// floating-point values in event content — only integers are permitted.
  ///
  /// Returns a [Map] with keys `displayName`, `lat`, `lng`, and optionally
  /// `osmId` when set.
  Map<String, Object?> toJson() {
    return {
      'displayName': displayName,
      // Stored as strings — Matrix event content rejects JSON floats.
      'lat': lat.toString(),
      'lng': lng.toString(),
      if (osmId != null) 'osmId': osmId,
    };
  }

  /// Deserialises a [MurmrLocation] from a JSON map previously produced by
  /// [toJson].
  ///
  /// `lat` and `lng` may be either strings (new format) or nums (legacy), so
  /// both are handled gracefully.
  ///
  /// [json] — the map to read from. Missing `lat`/`lng` default to `0.0`;
  /// missing `displayName` defaults to an empty string.
  ///
  /// Returns a [MurmrLocation] populated from [json].
  factory MurmrLocation.fromJson(Map<String, Object?> json) {
    double parseCoord(Object? v) {
      if (v is String) return double.tryParse(v) ?? 0.0;
      if (v is num) return v.toDouble();
      return 0.0;
    }

    return MurmrLocation(
      displayName: json['displayName'] as String? ?? '',
      lat: parseCoord(json['lat']),
      lng: parseCoord(json['lng']),
      osmId: json['osmId'] as String?,
    );
  }

  /// Constructs a [MurmrLocation] from a raw Nominatim search-result map.
  ///
  /// Requires `addressdetails=1` in the Nominatim request so that the
  /// structured `address` object is present. A short display name is derived
  /// from the address fields (place name, street, city, postcode) rather than
  /// using the verbose `display_name` string.
  ///
  /// Falls back to `display_name` if no structured address parts are found.
  ///
  /// [result] — a single entry from the Nominatim `/search?addressdetails=1`
  /// JSON array.
  ///
  /// Returns a [MurmrLocation] populated from the Nominatim result.
  factory MurmrLocation.fromNominatim(Map<String, Object?> result) {
    return MurmrLocation(
      displayName: _shortName(result),
      lat: double.tryParse(result['lat'] as String? ?? '') ?? 0.0,
      lng: double.tryParse(result['lon'] as String? ?? '') ?? 0.0,
      osmId: result['osm_id']?.toString(),
    );
  }

  /// Builds a concise display name from a Nominatim result with addressdetails.
  ///
  /// Priority order:
  /// 1. Named venue/place (e.g. "The Anchor") if it differs from the road.
  /// 2. House number + road, or just road.
  /// 3. City, town, or village.
  /// 4. Postcode.
  ///
  /// Falls back to `display_name` if the address object is absent.
  static String _shortName(Map<String, Object?> result) {
    final address = result['address'] as Map<String, Object?>? ?? {};

    final parts = <String>[];

    final name = result['name'] as String?;
    final road = address['road'] as String?;
    final houseNumber = address['house_number'] as String?;

    if (name != null && name.isNotEmpty && name != road) {
      // Named venue or place (pub, park, building, etc.)
      parts.add(name);
    } else if (houseNumber != null && road != null) {
      parts.add('$houseNumber $road');
    } else if (road != null) {
      parts.add(road);
    }

    final city =
        address['city'] as String? ??
        address['town'] as String? ??
        address['village'] as String? ??
        address['municipality'] as String?;
    if (city != null) parts.add(city);

    final postcode = address['postcode'] as String?;
    if (postcode != null) parts.add(postcode);

    return parts.isNotEmpty
        ? parts.join(', ')
        : result['display_name'] as String? ?? '';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MurmrLocation) return false;
    return displayName == other.displayName &&
        lat == other.lat &&
        lng == other.lng &&
        osmId == other.osmId;
  }

  @override
  int get hashCode => Object.hash(displayName, lat, lng, osmId);

  @override
  String toString() =>
      'MurmrLocation(displayName: $displayName, lat: $lat, lng: $lng, osmId: $osmId)';
}
