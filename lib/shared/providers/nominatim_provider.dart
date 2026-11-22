import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:murmr_mobile_app/shared/models/murmr_location.dart';

/// Nominatim search endpoint used for all location lookups.
const _kNominatimUrl = 'https://nominatim.openstreetmap.org/search';

/// HTTP headers required by the Nominatim usage policy.
const _kHeaders = {'User-Agent': 'murmr-app/1.0 (contact@murmr.coop)'};

/// Nominatim result `type` values that represent broad administrative areas.
///
/// Used by [HomeAreaSearchNotifier] to filter out specific venues and streets,
/// returning only town/city/district-level results suitable for a "home area"
/// preference.
const _kBroadAreaTypes = {
  'city',
  'town',
  'village',
  'suburb',
  'district',
  'borough',
  'quarter',
  'neighbourhood',
  'county',
  'municipality',
  'state_district',
  'administrative',
};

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
Future<List<Map<String, Object?>>> _fetchNominatim(String query) async {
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

// ---------------------------------------------------------------------------
// Event location search
// ---------------------------------------------------------------------------

/// Provider for [EventLocationSearchNotifier].
///
/// Auto-disposed because it is only needed while the event-creation form is
/// visible. Call `ref.read(eventLocationSearchProvider.notifier).search(q)` to
/// trigger a Nominatim lookup.
final eventLocationSearchProvider =
    AsyncNotifierProvider.autoDispose<
      EventLocationSearchNotifier,
      List<MurmrLocation>
    >(EventLocationSearchNotifier.new);

/// Notifier that manages an asynchronous Nominatim search for any location
/// type (venues, streets, pubs, parks, etc.).
///
/// Results are debounced by 300 ms so rapid keystrokes do not flood the API.
/// If a newer [search] call arrives before the debounce timer fires, the
/// previous request is discarded via an integer token.
class EventLocationSearchNotifier extends AsyncNotifier<List<MurmrLocation>> {
  /// Monotonically increasing counter used to detect stale requests.
  int _token = 0;

  @override
  Future<List<MurmrLocation>> build() async => [];

  /// Searches Nominatim for [query] and updates [state] with the results.
  ///
  /// Debounces by 300 ms. If [query] is empty, clears the results immediately
  /// without making a network request.
  ///
  /// [query] — the user-supplied search string.
  ///
  /// Side effect: sets [state] to [AsyncLoading] during the request, then to
  /// [AsyncData] or [AsyncError] once it completes.
  void search(String query) {
    // Increment the token so any in-flight request from a previous call will
    // detect that it is stale and discard its result.
    final myToken = ++_token;

    if (query.isEmpty) {
      state = const AsyncData([]);
      return;
    }

    state = const AsyncLoading();

    Future.delayed(const Duration(milliseconds: 300), () async {
      // Another call arrived after ours — discard this result.
      if (_token != myToken) return;

      try {
        final results = await _fetchNominatim(query);
        if (_token != myToken) return;

        state = AsyncData(results.map(MurmrLocation.fromNominatim).toList());
      } catch (e, st) {
        if (_token != myToken) return;
        state = AsyncError(e, st);
      }
    });
  }
}

// ---------------------------------------------------------------------------
// Home area search
// ---------------------------------------------------------------------------

/// Provider for [HomeAreaSearchNotifier].
///
/// Auto-disposed because it is only needed while the home-area settings screen
/// is visible. Call `ref.read(homeAreaSearchProvider.notifier).search(q)` to
/// trigger a lookup.
final homeAreaSearchProvider =
    AsyncNotifierProvider.autoDispose<
      HomeAreaSearchNotifier,
      List<MurmrLocation>
    >(HomeAreaSearchNotifier.new);

/// Notifier that manages a Nominatim search filtered to broad administrative
/// area types (cities, towns, villages, suburbs, districts, etc.).
///
/// Specific venues, streets, and postcodes are excluded so the user can only
/// select a meaningful "home area" granularity.
///
/// Results are debounced by 300 ms using the same token-based cancellation as
/// [EventLocationSearchNotifier].
class HomeAreaSearchNotifier extends AsyncNotifier<List<MurmrLocation>> {
  /// Monotonically increasing counter used to detect stale requests.
  int _token = 0;

  @override
  Future<List<MurmrLocation>> build() async => [];

  /// Searches Nominatim for [query], keeping only broad-area result types, and
  /// updates [state] with the filtered results.
  ///
  /// Debounces by 300 ms. If [query] is empty, clears the results immediately.
  ///
  /// [query] — the user-supplied search string.
  ///
  /// Side effect: sets [state] to [AsyncLoading] during the request, then to
  /// [AsyncData] or [AsyncError] once it completes.
  void search(String query) {
    final myToken = ++_token;

    if (query.isEmpty) {
      state = const AsyncData([]);
      return;
    }

    state = const AsyncLoading();

    Future.delayed(const Duration(milliseconds: 300), () async {
      if (_token != myToken) return;

      try {
        final results = await _fetchNominatim(query);
        if (_token != myToken) return;

        // Keep only broad administrative area types.
        final filtered = results
            .where((r) => _kBroadAreaTypes.contains(r['type'] as String?))
            .map(MurmrLocation.fromNominatim)
            .toList();

        state = AsyncData(filtered);
      } catch (e, st) {
        if (_token != myToken) return;
        state = AsyncError(e, st);
      }
    });
  }
}
