import 'package:flutter_test/flutter_test.dart';
import 'package:murmr_mobile_app/app/features/home/summary_row.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets('renders its label, chevron and fires onTap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      ShadcnApp(
        home: Scaffold(
          child: SummaryRow(
            icon: Icons.event,
            onTap: () => tapped = true,
            child: const Text('Add date & time'),
          ),
        ),
      ),
    );

    expect(find.text('Add date & time'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);

    await tester.tap(find.text('Add date & time'));
    expect(tapped, isTrue);
  });
}
