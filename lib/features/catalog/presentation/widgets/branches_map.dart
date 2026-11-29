import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';

/// Tile server for the map. Defaults to the public OpenStreetMap tiles, which are for development only:
/// production must set `--dart-define=MAP_TILE_URL=...` to a provider with its own key (see README).
const _tileUrl = String.fromEnvironment(
  'MAP_TILE_URL',
  defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
);

const _quito = LatLng(-0.2100, -78.4950);

/// Presentational map of the branches that have coordinates. Each marker carries the branch name, and the
/// distance too once the device position is known. Branches in [highlighted] and the device's [nearest]
/// branch are drawn in blue; the rest in orange. Tapping a marker reports its branch.
class BranchesMap extends StatelessWidget {
  const BranchesMap({
    super.key,
    required this.branches,
    required this.controller,
    this.nearest,
    this.highlighted = const {},
    this.distancesKm = const {},
    this.distanceLabel,
    this.onBranchTap,
  });

  final List<Branch> branches;
  final MapController controller;
  final Branch? nearest;

  /// Branch ids drawn in blue, for example the sedes closest to the one the person picked.
  final Set<String> highlighted;

  /// Distance in kilometres from the device, keyed by branch id. Empty until the device is located.
  final Map<String, double> distancesKm;

  /// Formats a distance for the marker label; the container owns the wording.
  final String Function(double km)? distanceLabel;

  /// Called with the branch whose marker was tapped.
  final void Function(Branch branch)? onBranchTap;

  @override
  Widget build(BuildContext context) {
    final placed = branches.where((branch) => branch.hasCoordinates).toList();
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 320,
        child: FlutterMap(
          mapController: controller,
          options: const MapOptions(initialCenter: _quito, initialZoom: 12),
          children: [
            TileLayer(
              urlTemplate: _tileUrl,
              userAgentPackageName: 'medilo_portal',
            ),
            MarkerLayer(
              markers: [
                for (final branch in placed)
                  Marker(
                    point: LatLng(branch.latitude!, branch.longitude!),
                    width: 170,
                    // Tall enough for the name, the distance and the pin together, so none of them overflows.
                    height: 90,
                    alignment: Alignment.bottomCenter,
                    child: Semantics(
                      button: onBranchTap != null,
                      label: 'Sucursal ${branch.name}',
                      child: GestureDetector(
                        onTap: onBranchTap == null
                            ? null
                            : () => onBranchTap!(branch),
                        child: _BranchMarker(
                          name: branch.name,
                          distance: distancesKm[branch.id],
                          formatDistance: distanceLabel,
                          isBlue:
                              highlighted.contains(branch.id) ||
                              identical(branch, nearest),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SimpleAttributionWidget(source: Text('© OpenStreetMap')),
          ],
        ),
      ),
    );
  }
}

class _BranchMarker extends StatelessWidget {
  const _BranchMarker({
    required this.name,
    required this.isBlue,
    this.distance,
    this.formatDistance,
  });

  final String name;
  final bool isBlue;
  final double? distance;
  final String Function(double km)? formatDistance;

  @override
  Widget build(BuildContext context) {
    final km = distance;
    final formatted = km == null || formatDistance == null
        ? null
        : formatDistance!(km);
    final accent = isBlue ? Tokens.blueDeep : Tokens.orange;
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 170),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isBlue ? Tokens.blueDeep : Tokens.slate200,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Tokens.slate900,
                ),
              ),
              if (formatted != null)
                Text(
                  formatted,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isBlue ? Tokens.blueDeep : Tokens.blueText,
                  ),
                ),
            ],
          ),
        ),
        Icon(Icons.location_on, size: 36, color: accent),
      ],
    );
  }
}
