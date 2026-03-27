import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hudl_mobile_app/providers/home_location_provider.dart';
import 'package:hudl_mobile_app/ui/components/home_area_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Settings screen for configuring the user's home area.
///
/// Displays a [HomeAreaPicker] backed by [homeLocationProvider]. The chosen
/// location is persisted to Matrix account data via
/// [HomeLocationNotifier.setHomeLocation] and later used to personalise
/// Nominatim search results across the app (e.g. pre-filtering events to the
/// user's region).
///
/// Shows a brief "why we ask" explanation card above the picker so the user
/// understands how their home area is used.
class LocationSettingsScreen extends HookConsumerWidget {
  /// Creates the [LocationSettingsScreen].
  const LocationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeLocationAsync = ref.watch(homeLocationProvider);

    return Scaffold(
      appBar: AppBar(title: shadcn.Text('Location').h4),
      body: shadcn.ShadcnUI(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Explanation card
              shadcn.Card(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline, size: 16),
                        const SizedBox(width: 8),
                        shadcn.Text('Why we ask').semiBold,
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your home area is used to focus location search '
                      'results when creating events. Only broad areas like '
                      'towns and city districts are stored — not your exact '
                      'address.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              shadcn.Text('Home area').h4,
              const SizedBox(height: 4),
              const Text(
                'Select a town, city, or district.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 12),

              // --- Picker — always rendered; shows current value if set
              homeLocationAsync.when(
                data: (current) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HomeAreaPicker(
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
                  ],
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(
                  'Error loading home area: $e',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
