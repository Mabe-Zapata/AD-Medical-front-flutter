import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/place.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/time_slot.dart';
import 'package:medicalbooking_portal/features/booking/domain/usecases/sede_choice.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/repositories/device_location_port.dart';

const _north = Branch(
  id: 'north',
  name: 'Sede Norte',
  address: 'Norte',
  latitude: -0.10,
  longitude: -78.48,
);
const _south = Branch(
  id: 'south',
  name: 'Sede Sur',
  address: 'Sur',
  latitude: -0.30,
  longitude: -78.55,
);
const _unplaced = Branch(
  id: 'unplaced',
  name: 'Sede Sin mapa',
  address: 'Centro',
);

TimeSlot _slot(String id, {String? sedeId}) => TimeSlot(
  id: id,
  startUtc: DateTime.utc(2026, 12, 1, 14),
  endUtc: DateTime.utc(2026, 12, 1, 14, 30),
  status: SlotStatus.available,
  place: sedeId == null
      ? null
      : Place(
          consultorioId: 'c-$sedeId',
          consultorioName: 'Consultorio',
          sedeId: sedeId,
          sedeName: sedeId,
        ),
);

void main() {
  test('the default sede is the one nearest to the patient', () {
    final sede = defaultSede([
      _south,
      _north,
    ], const DevicePosition(latitude: -0.11, longitude: -78.49));

    expect(sede, _north);
  });

  test('without a position the default sede is the first one listed', () {
    expect(defaultSede([_south, _north], null), _south);
  });

  test('without any branch there is no default sede', () {
    expect(
      defaultSede(const [], const DevicePosition(latitude: 0, longitude: 0)),
      isNull,
    );
  });

  test('a sede filter keeps only the slots of that sede, never the slots it cannot place', () {
    final slots = [
      _slot('a', sedeId: 'north'),
      _slot('b', sedeId: 'south'),
      _slot('c'),
    ];

    expect(slotsInSede(slots, _north).map((s) => s.id), ['a']);
  });

  test('when the API names no sede at all, the filter changes nothing and every slot stays', () {
    final slots = [_slot('a'), _slot('b')];

    expect(slotsInSede(slots, _north).map((s) => s.id), ['a', 'b']);
  });

  test('no sede filter keeps every slot', () {
    final slots = [_slot('a', sedeId: 'north'), _slot('b')];

    expect(slotsInSede(slots, null).map((s) => s.id), ['a', 'b']);
  });

  test('the other sedes with free times of the doctor are offered when the chosen one has none', () {
    final slots = [
      _slot('a', sedeId: 'south'),
      _slot('b', sedeId: 'south'),
      _slot('c', sedeId: 'north'),
    ];

    final offered = sedesWithSlots(slots, [_north, _south, _unplaced]);

    expect(offered.map((o) => o.sede.id), ['north', 'south']);
    expect(offered.map((o) => o.free), [1, 2]);
  });

  test('a sede with no free times is not offered', () {
    final offered = sedesWithSlots(
      [_slot('a', sedeId: 'north')],
      [_north, _south],
    );

    expect(offered.map((o) => o.sede.id), ['north']);
  });
}
