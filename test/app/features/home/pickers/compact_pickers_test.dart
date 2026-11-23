import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_date_picker.dart';
import 'package:murmr_mobile_app/app/features/home/pickers/compact_time_picker.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets('CompactDatePicker renders with no value', (tester) async {
    await tester.pumpWidget(
      ShadcnApp(
        home: Scaffold(
          child: CompactDatePicker(value: null, onChanged: (_) {}),
        ),
      ),
    );

    expect(find.byType(CompactDatePicker), findsOneWidget);
  });

  testWidgets('CompactTimePicker renders with no value', (tester) async {
    await tester.pumpWidget(
      ShadcnApp(
        home: Scaffold(
          child: CompactTimePicker(value: null, onChanged: (_) {}),
        ),
      ),
    );

    expect(find.byType(CompactTimePicker), findsOneWidget);
  });
}
