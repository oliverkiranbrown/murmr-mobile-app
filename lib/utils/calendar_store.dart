import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Persists calendar event IDs keyed by Matrix room ID across app sessions.
///
/// Backed by a JSON file in the app's documents directory. The store maps a
/// Matrix room ID (e.g. `!abc:murmr.coop`) to the platform calendar event ID
/// returned by [DeviceCalendar.instance.createEvent]. This allows the share
/// sheet to restore its "View in calendar" state on subsequent opens without
/// re-querying the native calendar.
///
/// All methods are safe to call concurrently — each reads and writes the full
/// file, which is small enough that races are inconsequential in practice.
class CalendarStore {
  static const _fileName = 'calendar_events.json';

  /// Resolves the backing JSON file in the documents directory.
  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  /// Reads the full store, returning an empty map if the file is absent or
  /// unparseable.
  static Future<Map<String, String>> _read() async {
    final file = await _file();
    if (!file.existsSync()) return {};
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is Map) {
        return Map<String, String>.from(
          decoded.map((k, v) => MapEntry(k.toString(), v.toString())),
        );
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  /// Saves [eventId] for [roomId], overwriting any previously stored value.
  ///
  /// [roomId] — Matrix room ID of the event room.
  /// [eventId] — platform calendar event ID returned by [DeviceCalendar].
  ///
  /// Throws [FileSystemException] if the documents directory is inaccessible.
  static Future<void> save(String roomId, String eventId) async {
    final data = await _read();
    data[roomId] = eventId;
    final file = await _file();
    await file.writeAsString(jsonEncode(data));
  }

  /// Returns the stored calendar event ID for [roomId], or `null` if the
  /// event has never been saved to the calendar from this device.
  ///
  /// [roomId] — Matrix room ID of the event room.
  static Future<String?> load(String roomId) async {
    final data = await _read();
    return data[roomId];
  }

  /// Removes the stored calendar event ID for [roomId].
  ///
  /// No-op if [roomId] is not present in the store.
  ///
  /// [roomId] — Matrix room ID of the event room.
  static Future<void> delete(String roomId) async {
    final data = await _read();
    if (!data.containsKey(roomId)) return;
    data.remove(roomId);
    final file = await _file();
    await file.writeAsString(jsonEncode(data));
  }
}
