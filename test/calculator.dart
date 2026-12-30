import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Presses [keys] on the open calculator, then closes it with the result.
Future<void> calculate(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tester.tap(find.widgetWithText(FilledButton, key));
    await tester.pump();
  }
  await tester.tap(find.byTooltip('Done'));
  await tester.pumpAndSettle();
}

/// Closes the calculator a new entry starts with, without an amount.
Future<void> closeCalculator(WidgetTester tester) async {
  await tester.tapAt(const Offset(5, 5));
  await tester.pumpAndSettle();
  expect(find.byTooltip('Done'), findsNothing);
}
