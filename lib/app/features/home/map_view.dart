import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:murmr_mobile_app/app/features/home/event_card.dart';
import 'package:murmr_mobile_app/app/features/home/map_view_widgets.dart';
import 'package:murmr_mobile_app/shared/models/murmr_event.dart';
import 'package:murmr_mobile_app/shared/providers/event_actions_provider.dart';
import 'package:murmr_mobile_app/shared/providers/event_list_provider.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:murmr_mobile_app/shared/time_view.dart';

/// Interactive map view for the home screen showing event locations as pins.
///
/// Events without a location are excluded from the map and counted in a
/// banner at the bottom. Tapping a pin shows the event card in a bottom
/// sheet; tapping the card navigates to the full [EventScreen].
///
/// The map auto-fits to show all pins in the current time period on first
/// load, and re-fits when the period changes.
class MapView extends ConsumerStatefulWidget {
  const MapView({super.key});

  @override
  ConsumerState<MapView> createState() => _MapViewState();
}

class _MapViewState extends ConsumerState<MapView> {
  final MapController _mapController = MapController();

  /// Index of the currently selected event in the filtered list, or -1.
  int _selectedIndex = -1;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(dayProvider);
    final selectedTimeView = ref.watch(timeViewProvider);
    final asyncEvents = ref.watch(murmrEventsProvider);

    return asyncEvents.when(
      data: (events) {
        final filtered = _filterToPeriod(
          events,
          selectedDate,
          selectedTimeView,
        );
        final withLocation = filtered
            .where((e) => e.$1.location != null)
            .toList();
        final withoutLocationCount = filtered.length - withLocation.length;

        if (withLocation.isEmpty) {
          return EmptyMapState(withoutLocationCount: filtered.length);
        }

        final markers = <Marker>[];
        for (int i = 0; i < withLocation.length; i++) {
          final loc = withLocation[i].$1.location!;
          final isSelected = i == _selectedIndex;
          markers.add(
            Marker(
              point: LatLng(loc.lat, loc.lng),
              width: isSelected ? 44 : 36,
              height: isSelected ? 44 : 36,
              child: GestureDetector(
                onTap: () => setState(() {
                  _selectedIndex = _selectedIndex == i ? -1 : i;
                }),
                child: PinDot(isSelected: isSelected),
              ),
            ),
          );
        }

        final bounds = LatLngBounds.fromPoints(
          withLocation
              .map((e) => LatLng(e.$1.location!.lat, e.$1.location!.lng))
              .toList(),
        );

        return Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCameraFit: withLocation.length == 1
                    ? null
                    : CameraFit.bounds(
                        bounds: bounds,
                        padding: const EdgeInsets.all(60),
                      ),
                initialCenter: withLocation.length == 1
                    ? LatLng(
                        withLocation.first.$1.location!.lat,
                        withLocation.first.$1.location!.lng,
                      )
                    : bounds.center,
                initialZoom: withLocation.length == 1 ? 15 : 13,
                onTap: (_, _) => setState(() => _selectedIndex = -1),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                  userAgentPackageName: 'coop.murmr.mobile',
                  retinaMode: true,
                  tileProvider: NetworkTileProvider(
                    cachingProvider: const DisabledMapCachingProvider(),
                  ),
                ),
                MarkerLayer(markers: markers),
              ],
            ),

            // "N events without locations" banner
            if (withoutLocationCount > 0)
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: NoLocationBanner(count: withoutLocationCount),
              ),

            // Selected event card bottom sheet
            if (_selectedIndex >= 0 && _selectedIndex < withLocation.length)
              Positioned(
                bottom: 16,
                left: 12,
                right: 12,
                child: GestureDetector(
                  onTap: () {
                    final item = withLocation[_selectedIndex];
                    context.push(
                      '/event',
                      extra: (
                        roomId: item.$2,
                        event: item.$1,
                        canEdit: item.$3,
                        hasAccepted: item.$4,
                      ),
                    );
                  },
                  child: MurmrEventCard(
                    event: withLocation[_selectedIndex].$1,
                    canEdit: withLocation[_selectedIndex].$3,
                    hasAccepted: withLocation[_selectedIndex].$4,
                    selectedDate: selectedDate,
                    onAccept: () => ref
                        .read(murmrEventActionsProvider)
                        .acceptEvent(withLocation[_selectedIndex].$2),
                    onDecline: () => ref
                        .read(murmrEventActionsProvider)
                        .declineEvent(withLocation[_selectedIndex].$2),
                  ),
                ),
              ),
          ],
        );
      },
      error: (e, st) => Center(child: Text('Error: $e')),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}

/// Filters events to the selected time period using the shared [isDateInPeriod].
List<(MurmrEvent, String, bool, bool)> _filterToPeriod(
  List<(MurmrEvent, String, bool, bool)> events,
  DateTime selectedDate,
  TimeView timeView,
) {
  return events
      .where((e) => isDateInPeriod(e.$1.startDate, selectedDate, timeView))
      .toList();
}



