import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/features/catalog/data/repositories/http_catalog_repository.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';

const _marketing = Branch(
  id: 'marketing-1',
  name: 'Sede de muestra',
  address: 'Av. Principal 123',
  latitude: -0.2050,
  longitude: -78.4900,
);

const _fallback = Catalog(branches: [_marketing], services: [], testTypes: []);

const _service = {
  'id': '6d5efc31-05d5-5ea7-9ec9-913ccfef48ea',
  'nombre': 'Consulta general',
  'duracion_min': 30,
  'precio_base': '25.00',
  'moneda': 'USD',
  'especialidad_id': null,
  'requiere_orden_medica': false,
};

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

HttpCatalogRepository _repo(MockClient client) => HttpCatalogRepository(
  ApiClient(
    client: client,
    baseUrl: 'http://api.test/api/v1',
    token: () => null,
  ),
  fallback: _fallback,
);

/// Answers each public endpoint with its own body; [sedes] is the body of GET /public/sedes.
MockClient _backend({required Object sedes, List<String>? paths}) =>
    MockClient((request) async {
      paths?.add(request.url.path);
      if (request.url.path == '/api/v1/public/services') {
        return _json({
          'items': [_service],
        });
      }
      if (request.url.path == '/api/v1/public/sedes') return _json(sedes);
      return http.Response('not found', 404);
    });

void main() {
  test(
    'maps the active services of GET /public/services, including money as text',
    () async {
      final catalog = await _repo(_backend(sedes: {'items': []}))
          .fetchCatalog();

      expect(catalog.services.single.name, 'Consulta general');
      expect(catalog.services.single.basePrice, 25);
      expect(catalog.services.single.needsDoctor, isFalse);
    },
  );

  test(
    'a visitor without a session loads the services and the sedes together',
    () async {
      final paths = <String>[];
      await _repo(_backend(sedes: {'items': []}, paths: paths)).fetchCatalog();

      expect(paths, ['/api/v1/public/services', '/api/v1/public/sedes']);
    },
  );

  test('places the sedes that have a map position and keeps the ones without one unplaced', () async {
    final catalog = await _repo(
      _backend(
        sedes: {
          'items': [
            {
              'id': 'b2a1c3d4-0000-4000-8000-000000000001',
              'nombre': 'Sede Norte',
              'direccion': 'Av. del Parque 480',
              'latitud': -0.2201,
              'longitud': -78.5123,
            },
            {
              'id': 'b2a1c3d4-0000-4000-8000-000000000002',
              'nombre': 'Sede Sur',
              'direccion': null,
              'latitud': null,
              'longitud': null,
            },
          ],
        },
      ),
    ).fetchCatalog();

    expect(catalog.branches.map((b) => b.name), ['Sede Norte', 'Sede Sur']);
    expect(catalog.branches.first.hasCoordinates, isTrue);
    expect(catalog.branches.first.latitude, -0.2201);
    expect(catalog.branches.first.longitude, -78.5123);
    expect(catalog.branches.last.hasCoordinates, isFalse);
    expect(catalog.branches.last.address, '');
  });

  test(
    'keeps the marketing branches while no active sede has a position yet',
    () async {
      final catalog = await _repo(_backend(sedes: {'items': []}))
          .fetchCatalog();

      expect(catalog.branches, [_marketing]);
    },
  );

  test('keeps the services and the marketing branches when the sedes endpoint is unavailable', () async {
    final repo = _repo(
      MockClient((request) async {
        if (request.url.path == '/api/v1/public/services') {
          return _json({
            'items': [_service],
          });
        }
        return http.Response('not found', 404);
      }),
    );

    final catalog = await repo.fetchCatalog();

    expect(catalog.services.single.name, 'Consulta general');
    expect(catalog.branches, [_marketing]);
  });
}
