import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/app/dependencies.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/appointment.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/time_slot.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/portal/presentation/controllers/portal_controller.dart';

import 'contingency_backend.dart';

PortalController _portal(AppDependencies deps) => PortalController(
  getMyAppointments: deps.getMyAppointments,
  getMyLabOrders: deps.getMyLabOrders,
  cancelAppointment: deps.cancelAppointment,
  startCheckout: deps.startCheckout,
  getCheckoutStatus: deps.getCheckoutStatus,
  reconcileCheckout: deps.reconcileCheckout,
  requestRefund: deps.requestRefund,
  getRefundStatus: deps.getRefundStatus,
  getSavedCard: deps.getSavedCard,
  removeSavedCard: deps.removeSavedCard,
  startCardSetup: deps.startCardSetup,
  session: deps.session,
  contingency: deps.contingency,
  getContingencyOrders: deps.getContingencyOrders,
);

Appointment _pendingAppointment() => Appointment(
  id: 'appt-1',
  patientId: 'patient-1',
  service: MedicalService(id: '', name: 'Consulta', durationMin: 30, basePrice: 0),
  slot: TimeSlot(
    id: 'slot-1',
    startUtc: DateTime.utc(2026, 12, 1, 14),
    endUtc: DateTime.utc(2026, 12, 1, 14, 30),
    status: SlotStatus.reserved,
    doctorId: 'doc-1',
  ),
  status: AppointmentStatus.pendingPayment,
  bookedAt: DateTime.utc(2026, 11, 29),
);

void main() {
  test('reads the results from the replica while the status says SQL is down', () async {
    final (backend, deps) = await signedInBackend(sqlUp: false);
    final controller = _portal(deps);

    await controller.load();

    expect(controller.contingency, isTrue);
    expect(backend.calls, contains('GET /api/v1/me/resultados-contingencia'));
    expect(backend.calls, isNot(contains('GET /api/v1/lab/orders')));
    expect(controller.contingencyOrders.single.results.single.analyte, 'Glucosa');
  });

  test('reads the primary results and no replica while the status is ok', () async {
    final (backend, deps) = await signedInBackend(sqlUp: true);
    final controller = _portal(deps);

    await controller.load();

    expect(controller.contingency, isFalse);
    expect(backend.calls, contains('GET /api/v1/lab/orders'));
    expect(backend.calls, isNot(contains('GET /api/v1/me/resultados-contingencia')));
  });

  test('switches to the replica when a primary read answers READ_ONLY_MODE', () async {
    final (backend, deps) = await signedInBackend(sqlUp: true, primaryReadOnly: true);
    final controller = _portal(deps);

    await controller.load();

    expect(controller.contingency, isTrue);
    expect(backend.calls, contains('GET /api/v1/me/resultados-contingencia'));
  });

  test('switches back to the primary when the status is ok and the primary read succeeds again', () async {
    final (backend, deps) = await signedInBackend(sqlUp: true, primaryReadOnly: true);
    final controller = _portal(deps);
    await controller.load();
    expect(controller.contingency, isTrue);

    backend.primaryReadOnly = false;
    await controller.load();

    expect(controller.contingency, isFalse);
    expect(backend.calls, contains('GET /api/v1/lab/orders'));
  });

  test('switches back to the primary by itself when the status recovers', () async {
    final (backend, deps) = await signedInBackend(sqlUp: false);
    final controller = _portal(deps);
    await controller.load();
    expect(controller.contingency, isTrue);

    backend.sqlUp = true;
    await deps.backendStatus!.poll();
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(controller.contingency, isFalse);
    expect(backend.calls, contains('GET /api/v1/lab/orders'));
  });

  test('sends no write while in contingency mode: cancel and pay only show the read-only message', () async {
    final (backend, deps) = await signedInBackend(sqlUp: false);
    final controller = _portal(deps);
    await controller.load();

    await controller.cancel(_pendingAppointment());
    final checkout = await controller.pay(_pendingAppointment());

    expect(checkout, isNull);
    expect(controller.error, isNotNull);
    expect(backend.writes, isEmpty);
  });
}
