import 'dart:convert';

import 'package:medicalbooking_portal/core/domain/app_error.dart';
import 'package:medicalbooking_portal/core/domain/ids.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/core/http/idempotency_key.dart';
import 'package:medicalbooking_portal/core/time/branch_time.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/appointment.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/appointment_doctor.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/doctor.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/place.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/reservation_result.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/time_slot.dart';
import 'package:medicalbooking_portal/features/booking/domain/repositories/appointment_repository.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';

/// Talks to /api/v1/availability and /api/v1/appointments.
///
/// The listing only carries the id, the state and the slot times: it has no service, price or reason.
/// The appointments created in this app run are remembered so they keep those details.
class HttpAppointmentRepository implements AppointmentRepository {
  HttpAppointmentRepository(this._api, {this._now = DateTime.now});

  final ApiClient _api;
  final DateTime Function() _now;
  final List<Appointment> _mine = [];

  /// The key of the reservation attempt still open, with the exact body it was sent for. Only a lost answer keeps
  /// it open, so the retry of the same reservation replays the same key; any other outcome ends the attempt.
  ({String body, String key})? _openReservation;

  @override
  Future<List<TimeSlot>> slotsForDay(DateTime day, {String? doctorId, String? serviceId}) async {
    final from = utcFromBranch(day.year, day.month, day.day, 0, 0);
    final json =
        await _api.get(
              '/availability',
              query: {
                'desde': _offsetIso(from),
                'hasta': _offsetIso(from.add(const Duration(days: 1))),
                'medico_id': ?doctorId,
                'servicio_id': ?serviceId,
              },
            )
            as Map<String, dynamic>;
    return [for (final item in json['items'] as List) _slot(item as Map<String, dynamic>)];
  }

  @override
  Future<List<Specialty>> specialties() async {
    final json = await _api.get('/specialties') as Map<String, dynamic>;
    return [
      for (final item in json['items'] as List)
        Specialty(
          id: (item as Map<String, dynamic>)['id'] as int,
          name: item['nombre'] as String,
          description: item['descripcion'] as String?,
        ),
    ];
  }

  @override
  Future<List<Doctor>> doctors({int? specialtyId}) async {
    final json =
        await _api.get('/doctors', query: {'especialidad_id': ?specialtyId?.toString()}) as Map<String, dynamic>;
    return [
      for (final item in json['items'] as List) _doctor(item as Map<String, dynamic>),
    ];
  }

  Doctor _doctor(Map<String, dynamic> json) => Doctor(
    id: json['id'] as String,
    name: json['nombre'] as String,
    durationMin: json['duracion_cita_min'] as int,
    specialties: [
      for (final e in json['especialidades'] as List)
        Specialty(id: (e as Map<String, dynamic>)['id'] as int, name: e['nombre'] as String),
    ],
  );

  @override
  Future<ReservationResult> reserve({
    required String patientId,
    required MedicalService service,
    required TimeSlot slot,
    String? reason,
  }) async {
    if (!isUuid(service.id)) {
      throw const AppError(ErrorKind.validation, 'service id is not a UUID (see SERVICES_JSON)');
    }
    final body = {'horario_id': slot.id, 'servicio_id': service.id, 'motivo': ?reason};
    final encoded = jsonEncode(body);
    // A retry of the same request after a lost answer reuses its key; anything else is a new attempt.
    final open = _openReservation;
    final key = open != null && open.body == encoded ? open.key : newIdempotencyKey();
    _openReservation = (body: encoded, key: key);
    final Map<String, dynamic> json;
    try {
      json =
          await _api.post('/appointments', headers: {'Idempotency-Key': key}, body: body) as Map<String, dynamic>;
    } on AppError catch (error) {
      if (!_isLostAnswer(error.kind)) _openReservation = null;
      // 409: another patient got the slot first.
      if (error.kind == ErrorKind.conflict) return SlotTaken(slot);
      rethrow;
    }
    _openReservation = null;
    final appointment = _appointment(json, patientId: patientId, service: service, slot: slot);
    _mine.insert(0, appointment);
    return Reserved(appointment);
  }

  @override
  Future<List<Appointment>> appointmentsOf(String patientId) async {
    final json = await _api.get('/appointments') as Map<String, dynamic>;
    return [for (final item in json['items'] as List) _listed(item as Map<String, dynamic>, patientId)];
  }

  @override
  Future<Appointment> cancel({required String patientId, required String appointmentId, String? reason}) async {
    final text = reason?.trim() ?? '';
    // The body is optional: only a non-blank patient reason is sent, as motivo_texto.
    final body = text.isEmpty ? null : {'motivo_texto': text};
    final json = await _api.post('/appointments/$appointmentId/cancel', body: body) as Map<String, dynamic>?;
    final status = json?['estado'] is String ? _status(json!['estado'] as String) : AppointmentStatus.cancelled;
    final index = _mine.indexWhere((a) => a.id == appointmentId && a.patientId == patientId);
    if (index >= 0) return _mine[index] = _mine[index].copyWith(status: status);
    final now = _now().toUtc();
    return _placeholder(appointmentId, patientId, now, now, status);
  }

  /// An appointment of the listing: what the API says, plus what this app run remembers about it.
  Appointment _listed(Map<String, dynamic> json, String patientId) {
    final paymentId = json['pago_id'] as String?;
    final refundState = json['reembolso_estado'] as String?;
    final id = json['id'] as String;
    final start = DateTime.parse(json['inicio'] as String).toUtc();
    final end = DateTime.parse(json['fin'] as String).toUtc();
    final status = _status(json['estado'] as String);
    final known = _mine.where((a) => a.id == id && a.patientId == patientId).firstOrNull;
    final doctor = _listedDoctor(json['medico']);
    final built = known == null ? _placeholder(id, patientId, start, end, status, doctor: doctor) : Appointment(
      id: id,
      patientId: patientId,
      service: known.service,
      slot: known.slot,
      status: status,
      reason: known.reason,
      bookedAt: known.bookedAt,
      reservationExpiresAt: known.reservationExpiresAt,
      doctor: doctor,
    );
    return built.copyWith(
      paymentId: paymentId,
      refundState: refundState,
      refundEligible: json['reembolso_elegible'] as bool?,
      refundBlockReason: json['reembolso_motivo'] as String?,
      place: _place(json['consultorio']),
    );
  }

  /// `consultorio` of a slot or an appointment: the consultorio and its sede, absent when the API omits it.
  Place? _place(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final sede = json['sede'];
    if (sede is! Map<String, dynamic>) return null;
    return Place(
      consultorioId: json['id'] as String,
      consultorioName: json['nombre'] as String,
      sedeId: sede['id'] as String,
      sedeName: sede['nombre'] as String,
    );
  }

  /// The listing does not say which service it was, so it is shown as a generic laboratory appointment with
  /// no price (a price of zero means "unknown").
  Appointment _placeholder(
    String id,
    String patientId,
    DateTime start,
    DateTime end,
    AppointmentStatus status, {
    AppointmentDoctor? doctor,
  }) => Appointment(
    id: id,
    patientId: patientId,
    service: MedicalService(
      id: '',
      name: 'Cita de laboratorio',
      durationMin: end.difference(start).inMinutes,
      basePrice: 0,
    ),
    slot: TimeSlot(id: id, startUtc: start, endUtc: end, status: SlotStatus.reserved, doctorId: ''),
    status: status,
    bookedAt: start,
    doctor: doctor,
  );

  /// `medico` of a listed appointment: the doctor's contact data, absent when the API does not name one.
  AppointmentDoctor? _listedDoctor(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return AppointmentDoctor(
      id: json['id'] as String,
      name: json['nombre'] as String,
      registration: json['registro_profesional'] as String?,
      phone: json['telefono'] as String?,
    );
  }

  TimeSlot _slot(Map<String, dynamic> json) => TimeSlot(
    id: json['horario_id'] as String,
    startUtc: DateTime.parse(json['inicio_utc'] as String).toUtc(),
    endUtc: DateTime.parse(json['fin_utc'] as String).toUtc(),
    // The API only lists free slots.
    status: SlotStatus.available,
    doctorId: json['medico_id'] as String,
    place: _place(json['consultorio']),
  );

  Appointment _appointment(
    Map<String, dynamic> json, {
    required String patientId,
    required MedicalService service,
    required TimeSlot slot,
  }) {
    final expires = json['expiracion_reserva'];
    return Appointment(
      id: json['id'] as String,
      patientId: patientId,
      service: service,
      slot: TimeSlot(
        id: slot.id,
        startUtc: slot.startUtc,
        endUtc: slot.endUtc,
        status: SlotStatus.reserved,
        doctorId: slot.doctorId,
      ),
      status: _status(json['estado'] as String),
      reason: json['motivo'] as String?,
      bookedAt: _now().toUtc(),
      reservationExpiresAt: expires is String ? DateTime.parse(expires).toUtc() : null,
    );
  }

  /// The request may have been applied although its answer was lost: a timeout, a dropped connection, a 502/503/504.
  bool _isLostAnswer(ErrorKind kind) => kind == ErrorKind.network || kind == ErrorKind.unavailable;

  AppointmentStatus _status(String code) => switch (code) {
    'PENDIENTE_PAGO' => AppointmentStatus.pendingPayment,
    'CONFIRMADA' => AppointmentStatus.confirmed,
    'COMPLETADA' => AppointmentStatus.completed,
    'CANCELADA' => AppointmentStatus.cancelled,
    'EXPIRADA' => AppointmentStatus.expired,
    'NO_ASISTIO' => AppointmentStatus.noShow,
    _ => throw AppError(ErrorKind.unknown, 'unknown appointment status $code'),
  };

  /// ISO-8601 with an explicit offset, as the API requires.
  String _offsetIso(DateTime utc) => '${utc.toUtc().toIso8601String().replaceFirst('Z', '')}+00:00';
}
