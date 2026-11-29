import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:medicalbooking_portal/app/app_scope.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/repositories/device_location_port.dart';
import 'package:medicalbooking_portal/features/catalog/domain/usecases/nearest_branch.dart';
import 'package:medicalbooking_portal/features/catalog/presentation/widgets/branch_detail_dialog.dart';
import 'package:medicalbooking_portal/features/catalog/presentation/widgets/branches_map.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/dotted_loader.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/gradient_button.dart';
import 'package:medicalbooking_portal/shared/presentation/layout/responsive.dart';

/// How many sedes the map and the list show at once: the closest to the person, or the first ones when the
/// position is not available.
const _shownCount = 5;

/// How many closest sedes the detail modal puts in blue.
const _closestCount = 3;

/// Container: asks the device for its position on load and shows only the [_shownCount] closest sedes on the
/// map and in the list. Without a position it offers a button to search again and shows the first sedes.
/// Tapping a sede opens its detail modal. The position never leaves the browser.
class BranchesMapSection extends StatefulWidget {
  const BranchesMapSection({super.key, required this.branches, this.deviceLocation});

  final List<Branch> branches;

  /// Overrides the app's device location; tests inject a fake. Null uses the one from [AppScope].
  final DeviceLocationPort? deviceLocation;

  @override
  State<BranchesMapSection> createState() => _BranchesMapSectionState();
}

class _BranchesMapSectionState extends State<BranchesMapSection> {
  /// After this long the browser is probably waiting on the permission prompt; say so instead of stalling silently.
  static const _slowAfter = Duration(seconds: 3);

  final _map = MapController();
  Timer? _slowTimer;
  bool _located = false;
  List<Branch> _nearby = const [];
  Branch? _nearest;
  Map<String, double> _distances = const {};
  Set<String> _highlighted = const {};
  String? _message;
  bool _locating = false;
  bool _slow = false;

  List<Branch> get _placed => widget.branches.where((branch) => branch.hasCoordinates).toList();

  /// What the map and the list show: the closest sedes once located, otherwise the first ones.
  List<Branch> get _shown => _located ? _nearby : _placed.take(_shownCount).toList();

  @override
  void initState() {
    super.initState();
    // Ask for the position as soon as the map is on screen; the browser shows its own permission prompt.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _placed.isNotEmpty) _locate();
    });
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _slow = false;
      _message = null;
    });
    _slowTimer?.cancel();
    _slowTimer = Timer(_slowAfter, () {
      if (mounted && _locating) setState(() => _slow = true);
    });

    final port = widget.deviceLocation ?? AppScope.of(context).deviceLocation;
    final position = await port.currentPosition();
    if (!mounted) return;

    if (position == null) {
      _finish(
        located: false,
        message:
            'Permite el acceso a tu ubicación para ver las sedes más cercanas. Mientras tanto te mostramos hasta $_shownCount sedes.',
      );
      return;
    }
    final placed = _placed;
    final closest = closestBranches(
      placed,
      latitude: position.latitude,
      longitude: position.longitude,
      count: _shownCount,
    );
    if (closest.isEmpty) {
      _finish(located: false, message: 'Ninguna sede tiene su ubicación registrada todavía.');
      return;
    }

    final distances = {
      for (final branch in placed)
        branch.id: distanceKm(position.latitude, position.longitude, branch.latitude!, branch.longitude!),
    };
    final nearest = closest.first;
    _map.move(LatLng(nearest.latitude!, nearest.longitude!), 14);
    setState(() {
      _locating = false;
      _slow = false;
      _located = true;
      _nearby = closest;
      _nearest = nearest;
      _distances = distances;
      _highlighted = const {};
      _message =
          'Estas son las ${closest.length} sedes más cercanas a ti. La más cercana es ${nearest.name}, a ${formatDistance(distances[nearest.id]!)}.';
    });
  }

  void _finish({required bool located, required String message}) => setState(() {
    _slowTimer?.cancel();
    _locating = false;
    _slow = false;
    _located = located;
    _message = message;
  });

  /// Opens the modal of one sede. Its distance from the device is shown when the position is known.
  Future<void> _openDetail(Branch branch) {
    final distance = _distances[branch.id];
    return showDialog<void>(
      context: context,
      builder: (_) => BranchDetailDialog(
        branch: branch,
        distanceText: distance == null ? null : formatDistance(distance),
        onNearby: () => _showClosestTo(branch),
      ),
    );
  }

  /// Puts [branch] and its closest shown sedes in blue and moves the map to it.
  void _showClosestTo(Branch branch) {
    final closest = nearestBranchesTo(_shown, branch, count: _closestCount);
    _map.move(LatLng(branch.latitude!, branch.longitude!), 13);
    setState(() {
      _highlighted = {branch.id, for (final near in closest) near.id};
      _message = closest.isEmpty
          ? '${branch.name} es la única sede con ubicación registrada.'
          : 'Las sedes más cercanas a ${branch.name} aparecen en azul.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final placed = _placed;
    if (placed.isEmpty) return const SizedBox.shrink();
    final shown = _shown;
    final wide = isWide(context);
    final map = BranchesMap(
      branches: shown,
      controller: _map,
      nearest: _nearest,
      highlighted: _highlighted,
      distancesKm: _distances,
      distanceLabel: formatDistance,
      onBranchTap: _openDetail,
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
          'Mira dónde quedan nuestras sedes, abre una para ver sus datos o consulta cuál te queda más cerca.',
          style: TextStyle(fontSize: 15, height: 1.6, color: Tokens.slate600),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: GradientButton(
            label: _located ? 'Actualizar sedes más cercanas' : 'Buscar las sedes más cercanas',
            trailing: Icons.near_me_outlined,
            onPressed: _locating ? null : _locate,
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
            child: Text(
              _message!,
              style: const TextStyle(fontSize: 15, height: 1.5, color: Tokens.slate900),
            ),
          ),
        ],
        const SizedBox(height: 24),
        _BranchList(
          branches: shown,
          distances: _distances,
          nearestId: _nearest?.id,
          highlightedIds: _highlighted,
          onOpen: _openDetail,
        ),
      ],
    );
    return Constrained(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 72),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: side),
                  const SizedBox(width: 56),
                  Expanded(child: map),
                ],
              )
            : Column(children: [side, const SizedBox(height: 24), map]),
      ),
    );
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _map.dispose();
    super.dispose();
  }
}

/// The shown sedes with their name and address. Once the position is known they are ordered by distance and
/// each row shows its kilometres. A row opens the sede's modal.
class _BranchList extends StatelessWidget {
  const _BranchList({
    required this.branches,
    required this.distances,
    required this.nearestId,
    required this.highlightedIds,
    required this.onOpen,
  });

  final List<Branch> branches;
  final Map<String, double> distances;
  final String? nearestId;
  final Set<String> highlightedIds;
  final void Function(Branch branch) onOpen;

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
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onOpen(branch),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 22,
                    color: branch.id == nearestId || highlightedIds.contains(branch.id)
                        ? Tokens.blueDeep
                        : Tokens.orange,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          branch.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Tokens.slate900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          branch.address,
                          style: const TextStyle(fontSize: 14, color: Tokens.slate600),
                        ),
                      ],
                    ),
                  ),
                  if (distances[branch.id] != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      formatDistance(distances[branch.id]!),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Tokens.blueText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Kilometres with one decimal from 1 km up, metres below that: "850 m", "2.3 km".
String formatDistance(double km) => km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';
