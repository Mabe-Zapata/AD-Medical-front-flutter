import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/core/format/es_format.dart';
import 'package:medicalbooking_portal/core/time/branch_time.dart';
import 'package:medicalbooking_portal/features/booking/domain/entities/appointment.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/entities/past_consultation.dart';
import 'package:medicalbooking_portal/features/past_consultations/domain/usecases/get_past_consultations.dart';
import 'package:medicalbooking_portal/shared/presentation/error_message.dart';

/// Shows what the doctor recorded at the close of a past appointment. A separate view from the lab results.
void showPastConsultationDialog(
  BuildContext context, {
  required Appointment appointment,
  required GetPastConsultations load,
}) {
  showDialog<void>(
    context: context,
    builder: (context) => _PastConsultationDialog(appointment: appointment, load: load),
  );
}

class _PastConsultationDialog extends StatefulWidget {
  const _PastConsultationDialog({required this.appointment, required this.load});

  final Appointment appointment;
  final GetPastConsultations load;

  @override
  State<_PastConsultationDialog> createState() => _PastConsultationDialogState();
}

class _PastConsultationDialogState extends State<_PastConsultationDialog> {
  PastConsultation? _consultation;
  bool _loading = true;
  bool _found = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final consultation = await widget.load.forAppointment(widget.appointment.id);
      if (!mounted) return;
      setState(() {
        _consultation = consultation;
        _found = consultation != null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    insetPadding: const EdgeInsets.all(20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.radiusMd)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: 20),
            _body(),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _header() {
    final start = branchTime(widget.appointment.slot.startUtc);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Consulta',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Tokens.blueText),
        ),
        const SizedBox(height: 4),
        Text(
          widget.appointment.service.name,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Tokens.slate900),
        ),
        const SizedBox(height: 4),
        Text(dateTimeLabel(start), style: const TextStyle(fontSize: 14, color: Tokens.muted)),
      ],
    );
  }

  Widget _body() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator(color: Tokens.orange)),
      );
    }
    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(describeError(_error!).message, style: const TextStyle(color: Tokens.slate600)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _fetch, child: const Text('Reintentar')),
        ],
      );
    }
    if (!_found) {
      return const Text(
        'Tu médico aún no registra la consulta de esta cita. Vuelve a consultarla más tarde.',
        style: TextStyle(color: Tokens.slate600),
      );
    }
    return _details(_consultation!);
  }

  Widget _details(PastConsultation consultation) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (consultation.doctorName != null) _line('Atendió', consultation.doctorName!),
      if (consultation.doctorLicense != null) _line('Registro profesional', consultation.doctorLicense!),
      const SizedBox(height: 12),
      _section('Diagnóstico', consultation.diagnosis, 'Tu médico no registró un diagnóstico.'),
      const SizedBox(height: 16),
      _section('Plan de tratamiento', consultation.treatmentPlan, 'Tu médico no registró un plan.'),
      const SizedBox(height: 16),
      const Text(
        'Lo registró tu médico al cerrar la consulta. Solo lectura.',
        style: TextStyle(fontSize: 13, color: Tokens.muted),
      ),
    ],
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      '$label: $value',
      style: const TextStyle(fontSize: 14, color: Tokens.slate600),
    ),
  );

  Widget _section(String title, String? text, String empty) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Tokens.slate900)),
      const SizedBox(height: 6),
      Text(
        text ?? empty,
        style: TextStyle(fontSize: 15, color: text == null ? Tokens.muted : Tokens.slate900),
      ),
    ],
  );
}
