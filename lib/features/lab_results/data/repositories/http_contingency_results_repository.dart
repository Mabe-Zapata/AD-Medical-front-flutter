import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/entities/contingency_order.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/entities/lab_order.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/repositories/contingency_results_repository.dart';

/// Talks to GET /api/v1/me/resultados-contingencia. Only the fields the replica sends are mapped; nothing is invented.
class HttpContingencyResultsRepository implements ContingencyResultsRepository {
  HttpContingencyResultsRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ContingencyOrder>> ordersOfPatient() async {
    final json = await _api.get('/me/resultados-contingencia') as Map<String, dynamic>;
    return [for (final item in json['ordenes'] as List) _order(item as Map<String, dynamic>)];
  }

  ContingencyOrder _order(Map<String, dynamic> json) {
    final diagnosis = json['diagnostico'];
    final date = json['fecha_orden'];
    return ContingencyOrder(
      id: json['id'] as String,
      status: _orderStatus(json['estado'] as String?),
      orderedOn: date is String ? DateTime.tryParse(date) : null,
      conclusion: diagnosis is Map<String, dynamic> ? diagnosis['conclusion'] as String? : null,
      results: [for (final item in json['resultados'] as List) _result(item as Map<String, dynamic>)],
    );
  }

  ContingencyResult _result(Map<String, dynamic> json) {
    final validated = json['validado_en'];
    return ContingencyResult(
      analyte: json['analito'] as String,
      valueText: json['valor_texto'] as String?,
      valueNumeric: (json['valor_numerico'] as num?)?.toDouble(),
      unit: json['unidad'] as String?,
      referenceMin: (json['referencia_min'] as num?)?.toDouble(),
      referenceMax: (json['referencia_max'] as num?)?.toDouble(),
      interpretation: _interpretation(json['interpretacion'] as String?),
      validatedAt: validated is String ? DateTime.tryParse(validated)?.toUtc() : null,
    );
  }

  OrderStatus? _orderStatus(String? code) => switch (code) {
    'SOLICITADA' => OrderStatus.requested,
    'EN_PROCESO' => OrderStatus.inProgress,
    'COMPLETADA' => OrderStatus.completed,
    'CANCELADA' => OrderStatus.cancelled,
    _ => null,
  };

  Interpretation? _interpretation(String? code) => switch (code) {
    'BAJO' => Interpretation.low,
    'DENTRO_REFERENCIA' => Interpretation.withinReference,
    'ALTO' => Interpretation.high,
    'NO_EVALUABLE' => Interpretation.notEvaluable,
    _ => null,
  };
}
