import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/features/lab_results/data/repositories/http_contingency_results_repository.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/entities/lab_order.dart';

void main() {
  test('reads the replica orders with their results and no invented test names', () async {
    final requests = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        requests.add(request.url.path);
        return http.Response(
          jsonEncode({
            'paciente_id': 'patient-1',
            'fuente': 'replica',
            'ordenes': [
              {
                'id': 'order-1',
                'fecha_orden': '2026-11-20',
                'estado': 'COMPLETADA',
                'resultados': [
                  {
                    'id': 'r-1',
                    'analito': 'Glucosa',
                    'valor_texto': null,
                    'valor_numerico': 92.0,
                    'unidad': 'mg/dL',
                    'referencia_min': 70.0,
                    'referencia_max': 99.0,
                    'interpretacion': 'DENTRO_REFERENCIA',
                    'validado_en': '2026-11-21T10:00:00+00:00',
                  },
                ],
                'diagnostico': {'estado': 'ACEPTADA', 'conclusion': 'Sin hallazgos', 'hallazgos': []},
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'https://portal.test/api/v1',
      retryDelays: const [],
    );

    final orders = await HttpContingencyResultsRepository(api).ordersOfPatient();

    expect(requests, ['/api/v1/me/resultados-contingencia']);
    expect(orders.single.id, 'order-1');
    expect(orders.single.orderedOn, DateTime(2026, 11, 20));
    expect(orders.single.status, OrderStatus.completed);
    expect(orders.single.conclusion, 'Sin hallazgos');
    final result = orders.single.results.single;
    expect(result.analyte, 'Glucosa');
    expect(result.valueNumeric, 92.0);
    expect(result.unit, 'mg/dL');
    expect(result.referenceMax, 99.0);
    expect(result.interpretation, Interpretation.withinReference);
  });

  test('leaves the conclusion empty when the order has no diagnosis', () async {
    final api = ApiClient(
      client: MockClient((request) async => http.Response(
        jsonEncode({
          'paciente_id': 'patient-1',
          'fuente': 'replica',
          'ordenes': [
            {'id': 'order-2', 'fecha_orden': null, 'estado': 'SOLICITADA', 'resultados': [], 'diagnostico': null},
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      )),
      baseUrl: 'https://portal.test/api/v1',
      retryDelays: const [],
    );

    final orders = await HttpContingencyResultsRepository(api).ordersOfPatient();

    expect(orders.single.conclusion, isNull);
    expect(orders.single.orderedOn, isNull);
    expect(orders.single.results, isEmpty);
  });
}
