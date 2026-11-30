// A consultation the treating doctor closed. Field names are English; the backend's Spanish fields are
// translated in the data layer.

/// What the doctor recorded at the end of one attention: the diagnosis, the plan and who attended.
class PastConsultation {
  const PastConsultation({
    required this.id,
    required this.startedAt,
    this.appointmentId,
    this.endedAt,
    this.diagnosis,
    this.treatmentPlan,
    this.doctorName,
    this.doctorLicense,
  });

  final String id;

  /// The appointment this attention belongs to. Null for an attention the backend has no appointment for.
  final String? appointmentId;
  final DateTime startedAt;
  final DateTime? endedAt;

  /// The doctor's diagnosis, as written when the consultation was closed. Null when none was recorded.
  final String? diagnosis;

  /// The treatment plan, when the doctor wrote one.
  final String? treatmentPlan;
  final String? doctorName;
  final String? doctorLicense;
}
