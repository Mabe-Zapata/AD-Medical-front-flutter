import 'package:medicalbooking_portal/features/booking/domain/entities/place.dart';

/// horarios_disponibles.estado
enum SlotStatus { available, reserved, blocked }

/// horarios_disponibles (times are UTC, as stored)
class TimeSlot {
  const TimeSlot({
    required this.id,
    required this.startUtc,
    required this.endUtc,
    required this.status,
    this.doctorId,
    this.place,
  });

  final String id;
  final DateTime startUtc;
  final DateTime endUtc;
  final SlotStatus status;

  /// Only known when the slot comes from the real API.
  final String? doctorId;

  /// Consultorio and sede of the slot; null when the API does not name them.
  final Place? place;

  bool get isAvailable => status == SlotStatus.available;
}
