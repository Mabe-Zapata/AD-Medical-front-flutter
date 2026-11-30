import '../entities/past_consultation.dart';

/// Port to the patient's past consultations. Implementations throw `AppError`.
abstract class PastConsultationRepository {
  /// The signed-in patient's consultations, newest first.
  Future<List<PastConsultation>> mine();
}
