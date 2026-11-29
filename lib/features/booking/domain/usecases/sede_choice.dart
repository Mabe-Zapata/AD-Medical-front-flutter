import 'package:medicalbooking_portal/features/booking/domain/entities/time_slot.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/repositories/device_location_port.dart';
import 'package:medicalbooking_portal/features/catalog/domain/usecases/nearest_branch.dart';

/// A sede and how many of the doctor's free times it has on the chosen day.
class SedeWithSlots {
  const SedeWithSlots(this.sede, this.free);

  final Branch sede;
  final int free;
}

/// The sede the booking starts with: the one nearest to the patient. Without a position, the first sede listed.
Branch? defaultSede(List<Branch> branches, DevicePosition? position) {
  if (branches.isEmpty) return null;
  if (position != null) {
    final nearest = nearestBranch(
      branches,
      latitude: position.latitude,
      longitude: position.longitude,
    );
    if (nearest != null) return nearest;
  }
  return branches.first;
}

/// The slots of [sede]. A slot the API does not place in a sede is left out when a sede is chosen. When the API names
/// no sede at all, there is nothing to filter by and every slot stays.
List<TimeSlot> slotsInSede(List<TimeSlot> slots, Branch? sede) {
  if (sede == null || slots.every((slot) => slot.place == null)) return slots;
  return [
    for (final slot in slots)
      if (slot.place?.sedeId == sede.id) slot,
  ];
}

/// The sedes that still have free times in [slots], in the order of [branches]. Used to offer the other sedes
/// when the chosen one has none.
List<SedeWithSlots> sedesWithSlots(
  List<TimeSlot> slots,
  List<Branch> branches,
) {
  final free = <String, int>{};
  for (final slot in slots) {
    final sedeId = slot.place?.sedeId;
    if (sedeId != null && slot.isAvailable) {
      free[sedeId] = (free[sedeId] ?? 0) + 1;
    }
  }
  return [
    for (final branch in branches)
      if ((free[branch.id] ?? 0) > 0) SedeWithSlots(branch, free[branch.id]!),
  ];
}
