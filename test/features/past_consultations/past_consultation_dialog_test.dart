import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/core/domain/app_error.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/appointment.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/time_slot.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/entities/past_consultation.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/repositories/past_consultation_repository.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/usecases/get_past_consultations.dart';
import 'package:medicalbooking_portal/features/past_consultations/presentation/widgets/past_consultation_dialog.dart';

class _FakeRepository implements PastConsultationRepository {
  _FakeRepository(this.respond);

  final Future<List<PastConsultation>> Function() respond;
  int calls = 0;

  @override
  Future<List<PastConsultation>> mine() {
    calls++;
    return respond();
  }
}

final _appointment = Appointment(
  id: 'APT-DONE',
  patientId: 'pac-1',
  service: const MedicalService(id: 'svc-1', name: 'Chequeo anual', durationMin: 30, basePrice: 0),
  slot: TimeSlot(
    id: 's',
    startUtc: DateTime.utc(2026, 9, 1, 14),
    endUtc: DateTime.utc(2026, 9, 1, 14, 30),
    status: SlotStatus.blocked,
  ),
  status: AppointmentStatus.completed,
  bookedAt: DateTime.utc(2026, 8, 20),
);

Future<void> _open(WidgetTester tester, PastConsultationRepository repository) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showPastConsultationDialog(
            context,
            appointment: _appointment,
            load: GetPastConsultations(repository),
          ),
          child: const Text('Abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the diagnosis, the plan and the doctor the consultation names', (tester) async {
    await _open(
      tester,
      _FakeRepository(() async => [
        PastConsultation(
          id: 'con-1',
          appointmentId: 'APT-DONE',
          startedAt: DateTime.utc(2026, 9, 1, 14),
          diagnosis: 'Sin hallazgos relevantes.',
          treatmentPlan: 'Control en 12 meses.',
          doctorName: 'Dra. Ortega',
        ),
      ]),
    );

    expect(find.text('Sin hallazgos relevantes.'), findsOneWidget);
    expect(find.text('Control en 12 meses.'), findsOneWidget);
    expect(find.text('Atendió: Dra. Ortega'), findsOneWidget);
  });

  testWidgets('says the doctor has not closed the consultation yet when none matches', (tester) async {
    await _open(tester, _FakeRepository(() async => const []));

    expect(find.textContaining('aún no registra la consulta'), findsOneWidget);
  });

  testWidgets('a failed read explains it and retries without closing the dialog', (tester) async {
    var attempts = 0;
    final repository = _FakeRepository(() async {
      attempts++;
      if (attempts == 1) throw const AppError(ErrorKind.network, 'socket down');
      return [
        PastConsultation(
          id: 'con-1',
          appointmentId: 'APT-DONE',
          startedAt: DateTime.utc(2026, 9, 1, 14),
          diagnosis: 'Recuperado tras reintentar.',
        ),
      ];
    });
    await _open(tester, repository);

    expect(find.textContaining('No pudimos conectarnos'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Recuperado tras reintentar.'), findsOneWidget);
    expect(repository.calls, 2);
  });
}
