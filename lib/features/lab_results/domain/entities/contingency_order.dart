import 'package:medicalbooking_portal/features/lab_results/domain/entities/lab_order.dart';

/// One order as the replica keeps it during an outage. The replica carries no test names, detail ids or doctor,
/// so this entity holds only what the response says.
class ContingencyOrder {
  const ContingencyOrder({
    required this.id,
    required this.results,
    this.status,
    this.orderedOn,
    this.conclusion,
  });

  final String id;

  /// Null when the replica sends a status code the app does not know.
  final OrderStatus? status;
  final DateTime? orderedOn;
  final List<ContingencyResult> results;

  /// The validated conclusion of the diagnosis, when the replica has one.
  final String? conclusion;
}

/// One analyte of a replica order.
class ContingencyResult {
  const ContingencyResult({
    required this.analyte,
    this.valueText,
    this.valueNumeric,
    this.unit,
    this.referenceMin,
    this.referenceMax,
    this.interpretation,
    this.validatedAt,
  });

  final String analyte;
  final String? valueText;
  final double? valueNumeric;
  final String? unit;
  final double? referenceMin;
  final double? referenceMax;
  final Interpretation? interpretation;
  final DateTime? validatedAt;
}
