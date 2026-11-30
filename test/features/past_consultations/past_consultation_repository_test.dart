import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/appointment.dart';
import 'package:medicalbooking_portal/features/past_consultations/data/repositories/demo_past_consultation_repository.dart';
import 'package:medicalbooking_portal/features/past_consultations/data/repositories/http_past_consultation_repository.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/usecases/get_past_consultations.dart';
import 'package:medicalbooking_portal/infrastructure/demo/demo_database.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  late List<http.Request> requests;

  GetPastConsultations useCase(http.Response Function(http.Request) respond) {
    requests = [];
    final client = MockClient((request) async {
      requests.add(request);
      return respond(request);
    });
    final api = ApiClient(client: client, baseUrl: '/api/v1', token: () => 'token', onUnauthorized: () {});
    return GetPastConsultations(HttpPastConsultationRepository(api));
  }

  http.Response Function(http.Request) backend({Object? items}) => (request) {
    if (request.url.path.endsWith('/me/historia')) {
      return _json({'paciente_id': 'pac-1', 'alergias': []});
    }
    return _json({
      'items': items ??
          [
            {
              'id': 'con-old',
              'cita_id': 'APT-OLD',
              'inicio_atencion': '2026-09-01T14:00:00Z',
              'fin_atencion': '2026-09-01T14:20:00Z',
              'observaciones': '  Hipertensión controlada  ',
              'plan_tratamiento': '   ',
              'medico': {'nombre': 'Dra. Ortega', 'registro_profesional': 'MED-7'},
            },
            {
              'id': 'con-new',
              'cita_id': 'APT-NEW',
              'inicio_atencion': '2026-10-05T15:00:00Z',
              'fin_atencion': null,
              'observaciones': null,
              'plan_tratamiento': 'Repetir glucosa',
              'medico': {'nombre': 'Dr. Mora', 'registro_profesional': null},
            },
          ],
    });
  };

  test('reads the patient id from today’s history, then lists that patient’s consultations', () async {
    final get = useCase(backend());

    await get();

    expect(requests.map((r) => r.url.path), [
      '/api/v1/me/historia',
      '/api/v1/patients/pac-1/historia/consultas',
    ]);
    final today = requests.first.url.queryParameters;
    expect(today['desde'], today['hasta']);
  });

  test('maps the Spanish fields, trims the text and leaves blanks out', () async {
    final items = await useCase(backend())();

    expect(items.map((c) => c.id), ['con-new', 'con-old'], reason: 'newest first');
    final old = items.last;
    expect(old.appointmentId, 'APT-OLD');
    expect(old.diagnosis, 'Hipertensión controlada');
    expect(old.treatmentPlan, isNull);
    expect(old.doctorName, 'Dra. Ortega');
    expect(old.doctorLicense, 'MED-7');
    expect(old.startedAt, DateTime.utc(2026, 9, 1, 14));

    final open = items.first;
    expect(open.diagnosis, isNull);
    expect(open.endedAt, isNull);
    expect(open.treatmentPlan, 'Repetir glucosa');
  });

  test('finds the consultation of one appointment, or none while the doctor has not closed it', () async {
    final get = useCase(backend());

    expect((await get.forAppointment('APT-OLD'))?.id, 'con-old');
    expect(await get.forAppointment('APT-MISSING'), isNull);
  });

  test('a patient with no consultations gets an empty list', () async {
    final items = await useCase(backend(items: []))();
    expect(items, isEmpty);
  });

  test('the demo shows only the completed appointments of the demo patient', () async {
    final db = DemoDatabase(latency: Duration.zero);
    final get = GetPastConsultations(DemoPastConsultationRepository(db));

    final items = await get();

    final completed = db.appointments
        .where((a) => a.status == AppointmentStatus.completed && a.patientId == db.patient.id)
        .map((a) => a.id);
    expect(items.map((c) => c.appointmentId), completed);
    expect(items.every((c) => c.diagnosis != null), isTrue);
  });
}
