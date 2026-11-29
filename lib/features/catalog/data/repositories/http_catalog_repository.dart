import 'package:medicalbooking_portal/core/http/api_client.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/repositories/catalog_repository.dart';

/// Reads the public catalog: the bookable services from `GET /public/services` and the active
/// sedes from `GET /public/sedes`, with their map position when the administrator set one.
///
/// The public landing loads before any sign-in, so both endpoints are public and need no session.
/// When the backend has no active sede with a position yet, or the sedes endpoint is unavailable,
/// the branches stay as the marketing content from [fallback], so the map is never blank.
class HttpCatalogRepository implements CatalogRepository {
  HttpCatalogRepository(this._api, {required this.fallback});

  final ApiClient _api;
  final Catalog fallback;

  @override
  Future<Catalog> fetchCatalog() async {
    final servicesJson =
        await _api.get('/public/services') as Map<String, dynamic>;
    final services = [
      for (final item in servicesJson['items'] as List)
        _service(item as Map<String, dynamic>),
    ];
    return Catalog(
      branches: await _branches(),
      services: services,
      testTypes: fallback.testTypes,
    );
  }

  Future<List<Branch>> _branches() async {
    try {
      final json = await _api.get('/public/sedes') as Map<String, dynamic>;
      final branches = [
        for (final item in json['items'] as List)
          _branch(item as Map<String, dynamic>),
      ];
      // The map places only sedes with a position: without one, the marketing branches keep it visible.
      final placed = branches.any((branch) => branch.hasCoordinates);
      return placed ? branches : fallback.branches;
    } on Exception {
      // The landing must still load when the sedes endpoint is missing or down.
      return fallback.branches;
    }
  }

  MedicalService _service(Map<String, dynamic> json) => MedicalService(
    id: json['id'] as String,
    name: json['nombre'] as String,
    durationMin: json['duracion_min'] as int,
    basePrice: double.parse(json['precio_base'].toString()),
    currency: json['moneda'] as String,
    specialtyId: json['especialidad_id'] as int?,
    requiresOrder: json['requiere_orden_medica'] as bool,
  );

  Branch _branch(Map<String, dynamic> json) => Branch(
    id: json['id'] as String,
    name: json['nombre'] as String,
    address: (json['direccion'] as String?) ?? '',
    latitude: _coordinate(json['latitud']),
    longitude: _coordinate(json['longitud']),
  );

  double? _coordinate(Object? value) =>
      value == null ? null : (value as num).toDouble();
}
