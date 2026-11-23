import 'dart:io';

import 'package:murmr_mobile_app/shared/models/murmr_location.dart';
import 'package:url_launcher/url_launcher.dart';

/// Launches an external maps application to display [location].
///
/// Platform behaviour:
/// - **iOS / macOS**: tries Apple Maps (`maps://`) first; falls back to
///   Google Maps (`https://maps.google.com/?q=lat,lng`) if Apple Maps is not
///   available.
/// - **Android**: uses the `geo:` intent (`geo:lat,lng?q=lat,lng(name)`),
///   which lets the user choose their preferred maps app.
/// - **Other / fallback**: opens OpenStreetMap in the default browser at the
///   given coordinates.
///
/// [location] — the location to display. Its [MurmrLocation.lat],
/// [MurmrLocation.lng], and [MurmrLocation.displayName] fields are used to
/// build the URL.
///
/// Does nothing (returns silently) if no suitable URL handler is found.
Future<void> launchMapsForLocation(MurmrLocation location) async {
  final lat = location.lat;
  final lng = location.lng;
  final name = Uri.encodeComponent(location.displayName);

  if (Platform.isIOS || Platform.isMacOS) {
    final appleUri = Uri.parse('maps://?q=$lat,$lng');
    if (await canLaunchUrl(appleUri)) {
      await launchUrl(appleUri);
      return;
    }
    // Fallback to Google Maps in the browser.
    final googleUri = Uri.parse('https://maps.google.com/?q=$lat,$lng');
    if (await canLaunchUrl(googleUri)) {
      await launchUrl(googleUri, mode: LaunchMode.externalApplication);
    }
    return;
  }

  if (Platform.isAndroid) {
    final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng($name)');
    if (await canLaunchUrl(geoUri)) {
      await launchUrl(geoUri);
      return;
    }
  }

  // Universal fallback: OpenStreetMap in the browser.
  final osmUri = Uri.parse(
    'https://www.openstreetmap.org/?mlat=$lat&mlon=$lng&zoom=15',
  );
  if (await canLaunchUrl(osmUri)) {
    await launchUrl(osmUri, mode: LaunchMode.externalApplication);
  }
}
