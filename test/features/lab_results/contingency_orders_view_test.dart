import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/entities/contingency_order.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/entities/lab_order.dart';
import 'package:medicalbooking_portal/features/lab_results/presentation/widgets/contingency_orders_view.dart';

void main() {
  testWidgets('shows the replica results read-only, under the backup notice, with no PDF action', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 1800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ContingencyOrdersView(
              orders: [
                ContingencyOrder(
                  id: 'order-1',
                  status: OrderStatus.completed,
                  orderedOn: DateTime(2026, 11, 20),
                  conclusion: 'Sin hallazgos',
                  results: const [
                    ContingencyResult(
                      analyte: 'Glucosa',
                      valueNumeric: 92,
                      unit: 'mg/dL',
                      referenceMin: 70,
                      referenceMax: 99,
                      interpretation: Interpretation.withinReference,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text(ContingencyOrdersView.notice), findsOneWidget);
    expect(find.text('Glucosa'), findsOneWidget);
    expect(find.text('Conclusión: Sin hallazgos'), findsOneWidget);
    expect(find.text('Ver PDF'), findsNothing);
  });
}
