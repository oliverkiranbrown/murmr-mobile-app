import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/providers/home_location_provider.dart';
import 'package:murmr_mobile_app/ui/components/home_area_picker.dart';
import 'package:murmr_mobile_app/utils/murmr_location.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Settings screen for configuring the user's home area.
///
/// Displays a [HomeAreaPicker] backed by [homeLocationProvider]. The chosen
/// location is persisted to Matrix account data via
/// [HomeLocationNotifier.setHomeLocation] and later used to personalise
/// Nominatim search results across the app (e.g. pre-filtering events to the
/// user's region).
class LocationSettingsScreen extends HookConsumerWidget {
  /// Creates the [LocationSettingsScreen].
  const LocationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeLocationAsync = ref.watch(homeLocationProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFEF6E7), // soft-peach-50
      appBar: AppBar(
        backgroundColor: const Color(0xFFFEF6E7),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: shadcn.Text('Location').h4,
      ),
      body: shadcn.ShadcnUI(
        child: Column(
          children: [
            const Divider(height: 1, color: Color(0xFFFBDA9D)),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Why we ask
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDEDCE), // soft-peach-100
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFBDA9D)),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: Color(0xFF797D86),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your home area focuses location search results '
                              'when creating events. Only broad areas like towns '
                              'and city districts are stored — not your exact '
                              'address.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF49505A),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'HOME AREA',
                      style: TextStyle(
                        color: Color(0xFF797D86),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // --- Picker
                    homeLocationAsync.when(
                      data: (current) => HomeAreaPicker(
                        value: current,
                        onChanged: (loc) {
                          if (loc != null) {
                            ref
                                .read(homeLocationProvider.notifier)
                                .setHomeLocation(loc);
                          } else {
                            ref
                                .read(homeLocationProvider.notifier)
                                .clearHomeLocation();
                          }
                        },
                      ),
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Text(
                        'Error loading home area: $e',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFFBDA9D)),

            // --- Bottom bar: shows saved location status
            homeLocationAsync.when(
              data: (current) => _LocationBottomBar(location: current),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom bar that surfaces the currently saved home area.
///
/// Shows a tick and the location's short name when set, or a muted prompt
/// when no area has been saved yet. The bar is purely informational —
/// saving happens immediately on selection in [HomeAreaPicker].
///
/// [location] — the currently persisted home area, or `null` if unset.
class _LocationBottomBar extends StatelessWidget {
  const _LocationBottomBar({required this.location});

  final MurmrLocation? location;

  @override
  Widget build(BuildContext context) {
    final isSet = location != null;
    final shortName = isSet
        ? location!.displayName.split(',').first.trim()
        : null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(
              isSet ? Icons.check_circle_outline : Icons.location_off_outlined,
              size: 20,
              color: isSet
                  ? const Color(0xFFE48A1B) // sandy-clay-500
                  : const Color(0xFF797D86),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: isSet
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          shortName!,
                          style: const TextStyle(
                            color: Color(0xFF18191B),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const Text(
                          'Home area saved',
                          style: TextStyle(
                            color: Color(0xFF797D86),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                  : const Text(
                      'No home area set — search above to add one',
                      style: TextStyle(color: Color(0xFF797D86), fontSize: 13),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
