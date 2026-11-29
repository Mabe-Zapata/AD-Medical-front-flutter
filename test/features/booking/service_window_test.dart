import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/core/time/branch_time.dart';
import 'package:medicalbooking_portal/features/booking/data/repositories/demo_appointment_repository.dart';
import 'package:medicalbooking_portal/infrastructure/demo/demo_database.dart';

void main() {
  // Samples every 15 minutes in the morning; consultations every 30 minutes in the afternoon.
  final day = DateTime(2026, 12, 7);

  Future<List<int>> branchHours(String serviceId) async {
    final repository = DemoAppointmentRepository(DemoDatabase(latency: Duration.zero));
    final slots = await repository.slotsForDay(day, serviceId: serviceId);
    return [for (final slot in slots) branchTime(slot.startUtc).hour];
  }

  test('sample collection is offered every 15 minutes from 08:00 until noon', () async {
    final repository = DemoAppointmentRepository(DemoDatabase(latency: Duration.zero));

    final slots = await repository.slotsForDay(day, serviceId: 'svc-blood');

    expect(slots.length, 16);
    expect(branchTime(slots.first.startUtc).hour, 8);
    expect(branchTime(slots.last.startUtc).hour, 11);
    expect(branchTime(slots.last.startUtc).minute, 45);
    expect(slots.every((slot) => slot.endUtc.difference(slot.startUtc).inMinutes == 15), isTrue);
  });

  test('no samples are collected on Sunday', () async {
    final repository = DemoAppointmentRepository(DemoDatabase(latency: Duration.zero));

    expect(await repository.slotsForDay(DateTime(2026, 12, 6), serviceId: 'svc-blood'), isEmpty);
  });

  test('a consultation is offered only in the afternoon window, from 12:00', () async {
    final hours = await branchHours('svc-consult');

    expect(hours, isNotEmpty);
    expect(hours.every((hour) => hour >= 12 && hour < 17), isTrue);
  });
}
