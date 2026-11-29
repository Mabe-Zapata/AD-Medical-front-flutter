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

http.Response _json(Object body) =>
    http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});

/// Answers the public catalog with the given sedes, and no services.
Future<Catalog> _catalogWith(List<Map<String, Object?>> sedes) {
  final client = MockClient((request) async {
    if (request.url.path == '/api/v1/public/services') {
      return _json({'items': []});
    }
    return _json({'items': sedes});
  });
  final repo = HttpCatalogRepository(
    ApiClient(client: client, baseUrl: 'http://api.test/api/v1', token: () => null),
    fallback: const Catalog(branches: [_marketing], services: [], testTypes: []),
  );
  return repo.fetchCatalog();
}

void main() {
  test('a registered sede with no position keeps the map on the marketing branches', () async {
    final catalog = await _catalogWith([
      {'id': 's1', 'nombre': 'Sede nueva', 'direccion': null, 'latitud': null, 'longitud': null},
    ]);

    expect(catalog.branches, [_marketing]);
  });

  test('once a sede has a position, the map shows the registered sedes', () async {
    final catalog = await _catalogWith([
      {'id': 's1', 'nombre': 'Sede nueva', 'direccion': null, 'latitud': null, 'longitud': null},
      {'id': 's2', 'nombre': 'Sede Norte', 'direccion': 'Av. 1', 'latitud': -0.18, 'longitud': -78.48},
    ]);

    expect(catalog.branches.map((b) => b.name), ['Sede nueva', 'Sede Norte']);
    expect(catalog.branches.where((b) => b.hasCoordinates).map((b) => b.name), ['Sede Norte']);
  });
}
