import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/app/dependencies.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/time_slot.dart';
import 'package:medicalbooking_portal/features/booking/presentation/controllers/booking_controller.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/infrastructure/demo/demo_database.dart';

import '../portal/contingency_backend.dart';

void main() {
  /// The reservation sends the service id, which the API only takes as a UUID.
  final service = MedicalService(
    id: '6f1c2e54-6b1e-4d2a-9c1e-2f4b8a7d9e10',
    name: 'Consulta',
    durationMin: 30,
    basePrice: 0,
  );

  BookingController booking(AppDependencies deps, DemoDatabase db) => BookingController(
    getDaySlots: deps.getDaySlots,
    listSpecialties: deps.listSpecialties,
    listDoctors: deps.listDoctors,
    getMyLabOrders: deps.getMyLabOrders,
    reserveAppointment: deps.reserveAppointment,
    session: deps.session,
    services: [service],
    branches: db.branches,
    devicePosition: () async => null,
    contingency: deps.contingency,
  );

  TimeSlot slot() => TimeSlot(
    id: 'slot-1',
    startUtc: DateTime.utc(2026, 12, 1, 14),
    endUtc: DateTime.utc(2026, 12, 1, 14, 30),
    status: SlotStatus.available,
    doctorId: 'doc-1',
  );

  test('does not send the reservation while in contingency mode', () async {
    final (backend, deps) = await signedInBackend(sqlUp: false);
    final controller = booking(deps, DemoDatabase(latency: Duration.zero));
    controller.selectSlot(slot());

    final appointment = await controller.confirm();

    expect(appointment, isNull);
    expect(controller.reserveError, isNotNull);
    expect(backend.writes, isEmpty);
  });

  test('still sends the reservation while the primary is up', () async {
    final (backend, deps) = await signedInBackend(sqlUp: true);
    final controller = booking(deps, DemoDatabase(latency: Duration.zero));
    controller.selectSlot(slot());

    await controller.confirm();

    expect(backend.writes, contains('POST /api/v1/appointments'));
  });
}
