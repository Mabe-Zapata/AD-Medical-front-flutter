import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/repositories/device_location_port.dart';
import 'package:medicalbooking_portal/features/catalog/presentation/widgets/branches_map_section.dart';

/// Answers with a fixed position, or with null when the person denied access.
class _FakeLocation implements DeviceLocationPort {
  _FakeLocation(this.position);

  final DevicePosition? position;
  int asked = 0;

  @override
  Future<DevicePosition?> currentPosition() async {
    asked++;
    return position;
  }
}

/// Seven placed sedes around Quito, one of them in Guayaquil, and one without a position.
const _sedes = [
  Branch(id: '1', name: 'Sede 1', address: 'Av. 1', latitude: -0.2200, longitude: -78.5100),
  Branch(id: '2', name: 'Sede 2', address: 'Av. 2', latitude: -0.2000, longitude: -78.4900),
  Branch(id: '3', name: 'Sede 3', address: 'Av. 3', latitude: -0.2300, longitude: -78.5300),
  Branch(id: '4', name: 'Sede 4', address: 'Av. 4', latitude: -0.1800, longitude: -78.4800),
  Branch(id: '5', name: 'Sede 5', address: 'Av. 5', latitude: -0.2500, longitude: -78.5500),
  Branch(id: '6', name: 'Sede 6', address: 'Av. 6', latitude: -0.3000, longitude: -78.4500),
  Branch(id: 'g', name: 'Sede Guayaquil', address: 'Av. G', latitude: -2.1900, longitude: -79.8900),
  Branch(id: 'n', name: 'Sede nueva', address: 'Av. N'),
];

Future<void> _mount(WidgetTester tester, DeviceLocationPort location) async {
  tester.view.physicalSize = const Size(1400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BranchesMapSection(branches: _sedes, deviceLocation: location),
        ),
      ),
    ),
  );
  // One frame runs the post-frame location request; the next one applies its result.
  await tester.pump();
  await tester.pump();
}

/// One list row per sede shown; the map draws the same sedes.
int _rows(WidgetTester tester) => find.byIcon(Icons.location_on_outlined).evaluate().length;

void main() {
  testWidgets('asks for the device position as soon as the map is shown', (tester) async {
    final location = _FakeLocation(null);

    await _mount(tester, location);

    expect(location.asked, 1);
  });

  testWidgets('with access, shows only the five sedes closest to the person', (tester) async {
    // Close to Sede 1 and Sede 2; Sede 6 and the Guayaquil sede are farther than the five closest.
    await _mount(tester, _FakeLocation(const DevicePosition(latitude: -0.2150, longitude: -78.5050)));

    expect(_rows(tester), 5);
    expect(find.text('Sede 1'), findsWidgets);
    expect(find.text('Sede 6'), findsNothing);
    expect(find.text('Sede Guayaquil'), findsNothing);
  });

  testWidgets('without access, offers the search button and shows only the first five sedes', (tester) async {
    await _mount(tester, _FakeLocation(null));

    expect(find.text('Buscar las sedes más cercanas'), findsOneWidget);
    expect(_rows(tester), 5);
    expect(find.text('Sede Guayaquil'), findsNothing);
  });
}
