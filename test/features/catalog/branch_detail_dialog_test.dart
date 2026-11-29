import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/presentation/widgets/branch_detail_dialog.dart';

const _centro = Branch(
  id: 'centro',
  name: 'Sede Centro',
  address: 'Av. Principal 123',
  latitude: -0.22,
  longitude: -78.51,
);

Future<void> _open(
  WidgetTester tester, {
  required VoidCallback onNearby,
  String? distance,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => BranchDetailDialog(
                  branch: _centro,
                  distanceText: distance,
                  onNearby: onNearby,
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'shows the sede name, its address and the distance from the device',
    (tester) async {
      await _open(tester, onNearby: () {}, distance: '850 m');

      expect(find.text('Sede Centro'), findsOneWidget);
      expect(find.text('Av. Principal 123'), findsOneWidget);
      expect(find.text('A 850 m de ti'), findsOneWidget);
    },
  );

  testWidgets('asks for the closest sedes and closes itself first', (
    tester,
  ) async {
    var asked = 0;
    await _open(tester, onNearby: () => asked++);

    await tester.tap(find.text('Ver sedes más cercanas'));
    await tester.pumpAndSettle();

    expect(asked, 1);
    expect(find.byType(BranchDetailDialog), findsNothing);
  });
}
