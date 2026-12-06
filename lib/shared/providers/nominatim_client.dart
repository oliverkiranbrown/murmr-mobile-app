import 'dart:convert';

import 'package:http/http.dart' as http;

// The Nominatim (OpenStreetMap) HTTP layer. Kept apart from the Riverpod
// notifiers so the request shape and the usage-policy headers can be read
// (and tested) without a provider container.

/// Nominatim search endpoint used for all location lookups.
const _kNominatimUrl = 'https://nominatim.openstreetmap.org/search';

/// HTTP headers required by the Nominatim usage policy.
const _kHeaders = {'User-Agent': 'murmr-app/1.0 (contact@murmr.coop)'};
// ---------------------------------------------------------------------------
// Shared fetch helper
// ---------------------------------------------------------------------------

/// Fetches Nominatim search results for [query], returning up to 5 matches
/// within Great Britain.
///
/// [query] — the free-text search string forwarded to Nominatim.
///
/// Returns a list of raw Nominatim result maps. Throws an [Exception] if the
/// HTTP request fails (non-200 status).
Future<List<Map<String, Object?>>> fetchNominatim(String query) async {
  final uri = Uri.parse(_kNominatimUrl).replace(
    queryParameters: {
      'q': query,
      'format': 'json',
      'countrycodes': 'gb',
      'limit': '5',
      // Structured address breakdown used by MurmrLocation.fromNominatim to
      // build a short display name rather than using the full display_name string.
      'addressdetails': '1',
    },
  );

  final response = await http.get(uri, headers: _kHeaders);

  if (response.statusCode != 200) {
    throw Exception('Nominatim request failed: ${response.statusCode}');
  }

  final decoded = json.decode(response.body) as List<dynamic>;
  return decoded.cast<Map<String, Object?>>();
}
