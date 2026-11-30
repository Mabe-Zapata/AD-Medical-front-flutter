import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/core/format/es_format.dart';
import 'package:medicalbooking_portal/core/time/branch_time.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/entities/contingency_order.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/entities/lab_order.dart';
import 'package:medicalbooking_portal/shared/presentation/molecules/info_banner.dart';

/// The replica's copy of the patient's results: read-only, under a notice that it may be out of date. There is no PDF
/// action because the replica carries no document id.
class ContingencyOrdersView extends StatelessWidget {
  const ContingencyOrdersView({super.key, required this.orders});

  static const notice = 'datos de respaldo, pueden no estar al día';

  final List<ContingencyOrder> orders;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const InfoBanner(message: notice, color: Tokens.info, icon: Icons.cloud_off_outlined),
      const SizedBox(height: 16),
      for (final order in orders) ...[
        _OrderCard(order: order),
        const SizedBox(height: 14),
      ],
    ],
  );
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final ContingencyOrder order;

  @override
  Widget build(BuildContext context) {
    final date = order.orderedOn;
    final title = [
      if (date != null) 'Orden del ${dayLabel(branchTime(date))}',
      ?_statusLabel(order.status),
    ].join(' · ');
    final conclusion = order.conclusion;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Tokens.slate200),
        borderRadius: BorderRadius.circular(Tokens.radiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.isEmpty ? 'Orden de laboratorio' : title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Tokens.orangeDeep),
            ),
            if (order.results.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Sin valores en la copia de respaldo.',
                  style: TextStyle(color: Tokens.slate600),
                ),
              ),
            for (final result in order.results) _ResultLine(result: result),
            if (conclusion != null) ...[
              const SizedBox(height: 10),
              Text('Conclusión: $conclusion', style: const TextStyle(color: Tokens.slate900)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultLine extends StatelessWidget {
  const _ResultLine({required this.result});

  final ContingencyResult result;

  @override
  Widget build(BuildContext context) {
    final unit = result.unit;
    final min = result.referenceMin;
    final max = result.referenceMax;
    final interpretation = _interpretationLabel(result.interpretation);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            result.analyte,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Tokens.slate900),
          ),
          Text(
            [_valueOf(result), ?unit].join(' '),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Tokens.slate900),
          ),
          if (min != null && max != null)
            Text(
              'Referencia: ${_number(min)} a ${_number(max)}',
              style: const TextStyle(fontSize: 12, color: Tokens.slate600),
            ),
          ?interpretation,
        ],
      ),
    );
  }
}

String _valueOf(ContingencyResult result) {
  final text = result.valueText;
  if (text != null) return text;
  final number = result.valueNumeric;
  return number == null ? 'Sin valor' : _number(number);
}

String _number(double value) => value == value.roundToDouble() ? value.toInt().toString() : value.toString();

Widget? _interpretationLabel(Interpretation? value) {
  final label = switch (value) {
    null => null,
    Interpretation.withinReference => 'En rango',
    Interpretation.low => 'Bajo',
    Interpretation.high => 'Alto',
    Interpretation.notEvaluable => 'Sin interpretar',
  };
  if (label == null) return null;
  return Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Tokens.slate600)),
  );
}

String? _statusLabel(OrderStatus? status) => switch (status) {
  null => null,
  OrderStatus.requested => 'Solicitada',
  OrderStatus.inProgress => 'En proceso',
  OrderStatus.completed => 'Completada',
  OrderStatus.cancelled => 'Cancelada',
};
