import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/presentation/widgets/about_section.dart';

const _sedes = [
  Branch(id: '1', name: 'Sede 1', address: 'Av. 1', latitude: -0.22, longitude: -78.51),
  Branch(id: '2', name: 'Sede 2', address: 'Av. 2', latitude: -0.20, longitude: -78.49),
  Branch(id: '3', name: 'Sede 3', address: 'Av. 3', latitude: -0.23, longitude: -78.53),
  Branch(id: '4', name: 'Sede 4', address: 'Av. 4', latitude: -0.18, longitude: -78.48),
  Branch(id: '5', name: 'Sede 5', address: 'Av. 5', latitude: -0.25, longitude: -78.55),
];

void main() {
  testWidgets('"Nosotros" lists only the first three sedes, not all of them', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: AboutSection(branches: _sedes))),
      ),
    );

    expect(find.text('Sede 1'), findsOneWidget);
    expect(find.text('Sede 2'), findsOneWidget);
    expect(find.text('Sede 3'), findsOneWidget);
    expect(find.text('Sede 4'), findsNothing);
    expect(find.text('Sede 5'), findsNothing);
  });
}
