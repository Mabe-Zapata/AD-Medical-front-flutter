import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/booking/data/repositories/demo_appointment_repository.dart';
import 'package:medicalbooking_portal/infrastructure/demo/demo_database.dart';

void main() {
  test('every demo slot names its sede, and a day offers more than one sede to choose from', () async {
    final db = DemoDatabase(latency: Duration.zero);
    final repository = DemoAppointmentRepository(db);

    final slots = await repository.slotsForDay(
      DateTime.now().add(const Duration(days: 3)),
    );

    expect(slots, isNotEmpty);
    expect(slots.every((slot) => slot.place != null), isTrue);
    expect(
      slots.map((slot) => slot.place!.sedeId).toSet().length,
      greaterThan(1),
    );
  });
}
