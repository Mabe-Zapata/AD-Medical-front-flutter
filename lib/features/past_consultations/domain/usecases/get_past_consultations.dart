import '../entities/past_consultation.dart';
import '../repositories/past_consultation_repository.dart';

class GetPastConsultations {
  const GetPastConsultations(this._repository);

  final PastConsultationRepository _repository;

  /// The patient's consultations, newest first. The backend already limits them to the patient's own.
  Future<List<PastConsultation>> call() async {
    final items = await _repository.mine();
    return [...items]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  /// The consultation of one appointment, or null when the doctor has not closed it.
  Future<PastConsultation?> forAppointment(String appointmentId) async {
    for (final item in await call()) {
      if (item.appointmentId == appointmentId) return item;
    }
    return null;
  }
}
