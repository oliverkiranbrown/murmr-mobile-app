import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/home/home_screen_widgets.dart';
import 'package:murmr_mobile_app/shared/providers/home_providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

/// Pumps an [EventViewSwitcher] backed by [container] so tests can read the
/// providers it mutates without reaching into the widget tree.
Future<void> _pump(WidgetTester tester, ProviderContainer container) {
  return tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const shadcn.ShadcnApp(
        home: Scaffold(body: EventViewSwitcher(isPastPeriod: false)),
      ),
    ),
  );
}

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  testWidgets('list icon switches to the list view', (tester) async {
    await _pump(tester, container);

    expect(container.read(eventViewProvider), EventView.list);

    // Move to the map, then back to the list via the hamburger icon.
    container.read(eventViewProvider.notifier).setMap();
    await tester.pump();
    expect(container.read(eventViewProvider), EventView.map);

    await tester.tap(find.byIcon(shadcn.BootstrapIcons.list));
    await tester.pump();

    expect(container.read(eventViewProvider), EventView.list);
  });

  testWidgets('list icon keeps the date already selected (#78)', (tester) async {
    await _pump(tester, container);

    // A date well away from today, so a reset to "today" is unmistakable.
    final selected = DateTime(2026, 3, 14);
    container.read(dayProvider.notifier).setDate(selected);
    container.read(eventViewProvider.notifier).setMap();
    await tester.pump();

    await tester.tap(find.byIcon(shadcn.BootstrapIcons.list));
    await tester.pump();

    expect(container.read(dayProvider), selected);
  });

  testWidgets('map and timeline icons keep the date already selected', (
    tester,
  ) async {
    await _pump(tester, container);

    final selected = DateTime(2026, 3, 14);
    container.read(dayProvider.notifier).setDate(selected);
    await tester.pump();

    await tester.tap(find.byIcon(shadcn.BootstrapIcons.map));
    await tester.pump();
    await tester.tap(find.byIcon(shadcn.BootstrapIcons.clockHistory));
    await tester.pump();

    expect(container.read(eventViewProvider), EventView.timeline);
    expect(container.read(dayProvider), selected);
  });
}
