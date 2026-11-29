import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:medicalbooking_portal/app/app_scope.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/usecases/nearest_branch.dart';
import 'package:medicalbooking_portal/features/catalog/presentation/widgets/branches_map.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/dotted_loader.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/gradient_button.dart';
import 'package:medicalbooking_portal/shared/presentation/layout/responsive.dart';

/// Container: asks the device for its position, ranks the branches by distance and shows the closest one.
/// The position never leaves the browser; it is used only to rank the branches shown here. The branch list
/// is shown from the start, so the section is useful before the position is known.
class BranchesMapSection extends StatefulWidget {
  const BranchesMapSection({super.key, required this.branches});

  final List<Branch> branches;

  @override
  State<BranchesMapSection> createState() => _BranchesMapSectionState();
}

class _BranchesMapSectionState extends State<BranchesMapSection> {
  /// After this long the browser is probably waiting on the permission prompt; say so instead of stalling silently.
  static const _slowAfter = Duration(seconds: 3);

  final _map = MapController();
  Branch? _nearest;
  Map<String, double> _distances = const {};
  String? _message;
  bool _locating = false;
  bool _slow = false;

  List<Branch> get _placed => widget.branches.where((branch) => branch.hasCoordinates).toList();

  Future<void> _findNearest() async {
    setState(() {
      _locating = true;
      _slow = false;
      _message = null;
    });
    Future<void>.delayed(_slowAfter, () {
      if (mounted && _locating) setState(() => _slow = true);
    });

    final position = await AppScope.of(context).deviceLocation.currentPosition();
    if (!mounted) return;

    final placed = _placed;
    if (position == null) {
      _finish(message: 'No pudimos obtener tu ubicación. Revisa que el navegador tenga permiso de ubicación.');
      return;
    }
    final nearest = nearestBranch(placed, latitude: position.latitude, longitude: position.longitude);
    if (nearest == null) {
      _finish(message: 'Ninguna sede tiene su ubicación registrada todavía.');
      return;
    }

    final distances = {
      for (final branch in placed)
        branch.id: distanceKm(position.latitude, position.longitude, branch.latitude!, branch.longitude!),
    };
    _map.move(LatLng(nearest.latitude!, nearest.longitude!), 14);
    setState(() {
      _locating = false;
      _slow = false;
      _nearest = nearest;
      _distances = distances;
      _message = 'La sede más cercana es ${nearest.name}, a ${formatDistance(distances[nearest.id]!)} de ti.';
    });
  }

  void _finish({required String message}) => setState(() {
    _locating = false;
    _slow = false;
    _message = message;
  });

  @override
  Widget build(BuildContext context) {
    final placed = _placed;
    if (placed.isEmpty) return const SizedBox.shrink();
    final wide = isWide(context);
    final map = BranchesMap(
      branches: widget.branches,
      controller: _map,
      nearest: _nearest,
      distancesKm: _distances,
      distanceLabel: formatDistance,
    );
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Encuentra tu sede',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Tokens.slate900),
        ),
        const SizedBox(height: 12),
        const Text(
          'Mira dónde quedan nuestras sedes o consulta cuál te queda más cerca.',
          style: TextStyle(fontSize: 15, height: 1.6, color: Tokens.slate600),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: GradientButton(
            label: 'Ver la sede más cercana',
            trailing: Icons.near_me_outlined,
            onPressed: _locating ? null : _findNearest,
          ),
        ),
        if (_locating) ...[
          const SizedBox(height: 16),
          const DottedLoader(label: 'Buscando tu ubicación…'),
        ],
        if (_slow) ...[
          const SizedBox(height: 10),
          const Text(
            'Si el navegador te pide permiso de ubicación, acéptalo para continuar.',
            style: TextStyle(fontSize: 14, height: 1.5, color: Tokens.slate600),
          ),
        ],
        if (_message != null) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(_message!, style: const TextStyle(fontSize: 15, height: 1.5, color: Tokens.slate900)),
          ),
        ],
        const SizedBox(height: 24),
        _BranchList(branches: placed, distances: _distances, nearestId: _nearest?.id),
      ],
    );
    return Constrained(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 72),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [Expanded(child: side), const SizedBox(width: 56), Expanded(child: map)],
              )
            : Column(children: [side, const SizedBox(height: 24), map]),
      ),
    );
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }
}

/// Every branch with its name and address. Once the position is known it is ordered by distance and each row
/// shows its kilometres, so the list answers "which one is closest" without reading the map.
class _BranchList extends StatelessWidget {
  const _BranchList({required this.branches, required this.distances, required this.nearestId});

  final List<Branch> branches;
  final Map<String, double> distances;
  final String? nearestId;

  @override
  Widget build(BuildContext context) {
    final sorted = [...branches]
      ..sort(
        (a, b) => (distances[a.id] ?? double.infinity).compareTo(distances[b.id] ?? double.infinity),
      );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final branch in sorted)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 22,
                  color: branch.id == nearestId ? Tokens.blueDeep : Tokens.orange,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        branch.name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Tokens.slate900),
                      ),
                      const SizedBox(height: 2),
                      Text(branch.address, style: const TextStyle(fontSize: 14, color: Tokens.slate600)),
                    ],
                  ),
                ),
                if (distances[branch.id] != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    formatDistance(distances[branch.id]!),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Tokens.blueText),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Kilometres with one decimal from 1 km up, metres below that: "850 m", "2.3 km".
String formatDistance(double km) => km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
