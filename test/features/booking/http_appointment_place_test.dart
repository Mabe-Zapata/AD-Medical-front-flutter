import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/features/booking/data/repositories/http_appointment_repository.dart';

// The API names where a slot or an appointment is attended: its consultorio and that consultorio's sede.
const _consultorio = {
  'id': 'c-2',
  'nombre': 'Consultorio 2',
  'sede': {'id': 's-norte', 'nombre': 'Sede Norte'},
};

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

HttpAppointmentRepository _repo(MockClient client) => HttpAppointmentRepository(
  ApiClient(
    client: client,
    baseUrl: 'http://api.test/api/v1',
    token: () => 'jwt',
  ),
  now: () => DateTime.utc(2026, 11, 3, 12),
);

void main() {
  test(
    'a slot carries the consultorio and sede the API names for it',
    () async {
      final repo = _repo(
        MockClient(
          (request) async => _json({
            'items': [
              {
                'horario_id': 'h-1',
                'medico_id': 'doc-1',
                'inicio_utc': '2026-11-04T14:00:00+00:00',
                'fin_utc': '2026-11-04T14:30:00+00:00',
                'consultorio': _consultorio,
              },
              {
                'horario_id': 'h-2',
                'medico_id': 'doc-1',
                'inicio_utc': '2026-11-04T14:30:00+00:00',
                'fin_utc': '2026-11-04T15:00:00+00:00',
              },
            ],
          }),
        ),
      );

      final slots = await repo.slotsForDay(DateTime(2026, 11, 4));

      expect(slots[0].place?.sedeName, 'Sede Norte');
      expect(slots[0].place?.sedeId, 's-norte');
      expect(slots[0].place?.consultorioName, 'Consultorio 2');
      expect(slots[0].place?.consultorioId, 'c-2');
      expect(slots[1].place, isNull);
    },
  );

  test(
    'a listed appointment carries the consultorio and sede of its agenda',
    () async {
      final repo = _repo(
        MockClient(
          (request) async => _json({
            'items': [
              {
                'id': 'apt-1',
                'estado': 'CONFIRMADA',
                'inicio': '2026-11-04T14:00:00+00:00',
                'fin': '2026-11-04T14:30:00+00:00',
                'consultorio': _consultorio,
              },
              {
                'id': 'apt-2',
                'estado': 'CONFIRMADA',
                'inicio': '2026-11-05T14:00:00+00:00',
                'fin': '2026-11-05T14:30:00+00:00',
              },
            ],
          }),
        ),
      );

      final listed = await repo.appointmentsOf('u1');

      expect(listed[0].place?.sedeName, 'Sede Norte');
      expect(listed[0].place?.consultorioName, 'Consultorio 2');
      expect(listed[1].place, isNull);
    },
  );
}
