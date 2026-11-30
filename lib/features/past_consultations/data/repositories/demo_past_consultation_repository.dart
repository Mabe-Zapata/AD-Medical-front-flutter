import 'package:medicalbooking_portal/features/booking/domain/entities/appointment.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/entities/past_consultation.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/repositories/past_consultation_repository.dart';
import 'package:medicalbooking_portal/infrastructure/demo/demo_database.dart';

/// Demo consultations: one for each completed appointment of the demo patient.
class DemoPastConsultationRepository implements PastConsultationRepository {
  const DemoPastConsultationRepository(this._db);

  final DemoDatabase _db;

  @override
  Future<List<PastConsultation>> mine() async {
    await _db.simulateLatency();
    final completed = _db.appointments.where(
      (a) => a.patientId == _db.patient.id && a.status == AppointmentStatus.completed,
    );
    return [for (final appointment in completed) _from(appointment)];
  }

  PastConsultation _from(Appointment appointment) => PastConsultation(
    id: 'demo-consultation-${appointment.id}',
    appointmentId: appointment.id,
    startedAt: appointment.slot.startUtc,
    endedAt: appointment.slot.endUtc,
    diagnosis: 'Sin hallazgos relevantes en el chequeo anual.',
    treatmentPlan: 'Mantener hábitos saludables y repetir el control en 12 meses.',
    doctorName: appointment.doctor?.name ?? 'Médico tratante',
  );
}
