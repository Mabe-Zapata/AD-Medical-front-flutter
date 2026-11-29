import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/shared/presentation/molecules/personal_data_fields.dart';

void main() {
  testWidgets('a day that is not in the list is cleared when the person leaves the field', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BirthDateField(value: null, onChanged: (_) {}, today: DateTime(2026, 11, 14)),
        ),
      ),
    );

    final day = find.descendant(of: find.byKey(const ValueKey('birth-date')), matching: find.byType(TextField)).at(0);
    await tester.tap(day);
    await tester.pumpAndSettle();
    await tester.enterText(day, '99');
    await tester.pumpAndSettle();

    // Leaving for the month list.
    await tester.tap(find.text('Mes'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(day).controller!.text, '');
  });
}
