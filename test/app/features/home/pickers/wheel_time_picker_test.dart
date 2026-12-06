import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_column.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_picker_chrome.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/wheel_time_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  // The drum, the selection band and the fades are separate widgets now, and
  // the chrome returns Positioned ones — this asserts the picker's Stack still
  // lays all of it out without a parent-data error.
  testWidgets('WheelTimePickerContent renders two drums and its chrome', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ShadcnApp(
        home: Scaffold(
          child: WheelTimePickerContent(
            initialValue: TimeOfDay(hour: 9, minute: 30),
          ),
        ),
      ),
    );

    expect(find.byType(WheelColumn), findsNWidgets(2));
    expect(find.byType(WheelSelectionBand), findsOneWidget);
    expect(find.byType(WheelFadeGradient), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
