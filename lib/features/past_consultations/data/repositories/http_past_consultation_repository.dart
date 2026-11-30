import 'package:medicalbooking_portal/core/domain/personal_data.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/core/time/branch_time.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/entities/past_consultation.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/repositories/past_consultation_repository.dart';

/// Talks to `/patients/{id}/historia/consultas`. The patient id is not in the portal's session, so it is read
/// from `/me/historia` first, for today only to keep that response small.
class HttpPastConsultationRepository implements PastConsultationRepository {
  const HttpPastConsultationRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<PastConsultation>> mine() async {
    final today = isoDate(branchToday());
    final own = await _api.get('/me/historia', query: {'desde': today, 'hasta': today}) as Map<String, dynamic>;
    final patientId = own['paciente_id'] as String;
    final json = await _api.get('/patients/$patientId/historia/consultas') as Map<String, dynamic>;
    return [for (final item in _list(json['items'])) _consultation(item)];
  }

  PastConsultation _consultation(Map<String, dynamic> e) {
    final doctor = e['medico'] as Map<String, dynamic>? ?? const {};
    final ended = e['fin_atencion'] as String?;
    return PastConsultation(
      id: e['id'] as String,
      appointmentId: e['cita_id'] as String?,
      startedAt: DateTime.parse(e['inicio_atencion'] as String).toUtc(),
      endedAt: ended == null ? null : DateTime.parse(ended).toUtc(),
      diagnosis: _text(e['observaciones']),
      treatmentPlan: _text(e['plan_tratamiento']),
      doctorName: doctor['nombre'] as String?,
      doctorLicense: doctor['registro_profesional'] as String?,
    );
  }

  /// Blank text from the API means nothing was written.
  String? _text(Object? value) {
    final text = (value as String?)?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  List<Map<String, dynamic>> _list(Object? value) =>
      (value as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
}
