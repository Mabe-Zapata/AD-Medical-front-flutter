import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medicalbooking_portal/app/dependencies.dart';
import 'package:medicalbooking_portal/features/auth/data/session/memory_session_store.dart';

/// A fake backend for the contingency tests: the status probe, the sign-in, the primary reads and the replica read.
class ContingencyBackend {
  ContingencyBackend({this.sqlUp = true, this.primaryReadOnly = false});

  /// Whether the status probe reports Azure SQL as up.
  bool sqlUp;

  /// Whether the primary appointment read answers 503 READ_ONLY_MODE.
  bool primaryReadOnly;

  /// Every request as `METHOD /path`, in order.
  final List<String> calls = [];

  late final MockClient client = MockClient(_answer);

  /// The requests that would change data.
  List<String> get writes => calls
      .where((c) => c.startsWith('POST ') || c.startsWith('PUT ') || c.startsWith('DELETE '))
      .toList();

  /// The API composition root, wired to this fake backend.
  AppDependencies dependencies() => AppDependencies.api(
    apiBaseUrl: '/api/v1',
    client: client,
    store: MemorySessionStore(),
    services: const [],
  );

  Future<http.Response> _answer(http.Request request) async {
    calls.add('${request.method} ${request.url.path}');
    switch (request.url.path) {
      case '/health/dependencies':
        return _json({
          'status': sqlUp ? 'ok' : 'degraded',
          'checks': {'sql': sqlUp ? 'up' : 'down', 'supabase': 'up', 'mongo': 'up'},
        }, 200);
      case '/api/v1/auth/login':
        return _json({'access_token': 'jwt', 'token_type': 'Bearer', 'expires_in': 900}, 200);
      case '/api/v1/me':
        return _json({'id': 'patient-1', 'roles': ['PACIENTE'], 'permissions': ['citas.reservar']}, 200);
      case '/api/v1/appointments':
        return primaryReadOnly
            ? _json({'code': 'READ_ONLY_MODE', 'detail': 'read only'}, 503)
            : _json({'items': []}, 200);
      case '/api/v1/lab/orders':
        return _json({'items': []}, 200);
      case '/api/v1/me/payment-methods':
        return _json({'items': []}, 200);
      case '/api/v1/me/resultados-contingencia':
        return _json({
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
                  'validado_en': null,
                },
              ],
              'diagnostico': null,
            },
          ],
        }, 200);
      default:
        return _json({'detail': 'not part of the contingency test backend'}, 404);
    }
  }
}

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// A backend with the status probed and a patient signed in.
Future<(ContingencyBackend, AppDependencies)> signedInBackend({
  required bool sqlUp,
  bool primaryReadOnly = false,
}) async {
  final backend = ContingencyBackend(sqlUp: sqlUp, primaryReadOnly: primaryReadOnly);
  final deps = backend.dependencies();
  await deps.backendStatus!.poll();
  await deps.session.signIn(
    'paciente@example.test',
    'clave-de-prueba-${DateTime.now().microsecondsSinceEpoch}',
  );
  // The sign-in is setup, not part of the behavior under test.
  backend.calls.clear();
  return (backend, deps);
}
