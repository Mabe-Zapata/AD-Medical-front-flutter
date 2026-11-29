import 'package:flutter_test/flutter_test.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/features/catalog/domain/usecases/nearest_branch.dart';

const _norte = Branch(id: 'norte', name: 'Norte', address: '', latitude: -0.1800, longitude: -78.4800);
const _centro = Branch(id: 'centro', name: 'Centro', address: '', latitude: -0.2200, longitude: -78.5100);
const _sur = Branch(id: 'sur', name: 'Sur', address: '', latitude: -0.2900, longitude: -78.5200);
const _valle = Branch(id: 'valle', name: 'Valle', address: '', latitude: -0.3000, longitude: -78.4500);
const _sinUbicacion = Branch(id: 'nueva', name: 'Nueva', address: '');

void main() {
  test('lists the closest sedes to the picked one first, leaving the picked one out', () {
    // From Centro: Norte is about 5 km away and Sur about 8 km; Valle is farther than both.
    final closest = nearestBranchesTo([_norte, _centro, _sur, _valle], _centro, count: 2);

    expect(closest.map((b) => b.id), ['norte', 'sur']);
  });

  test('skips sedes without a position, both as candidates and as the origin', () {
    expect(nearestBranchesTo([_norte, _sinUbicacion, _centro], _centro).map((b) => b.id), ['norte']);
    expect(nearestBranchesTo([_norte, _centro], _sinUbicacion), isEmpty);
  });

  test('returns nothing when the picked sede is the only one placed', () {
    expect(nearestBranchesTo([_centro], _centro), isEmpty);
  });

  test('ranks the sedes from a position and keeps only the closest ones, nearest first', () {
    // From a point near Centro: Centro, Norte and Sur are the three closest; Valle is the farthest.
    final closest = closestBranches(
      [_valle, _sur, _norte, _centro],
      latitude: -0.2150,
      longitude: -78.5050,
      count: 3,
    );

    expect(closest.map((b) => b.id), ['centro', 'norte', 'sur']);
  });

  test('a position ranks sedes without coordinates out of the result', () {
    final closest = closestBranches(
      [_sinUbicacion, _centro],
      latitude: -0.2150,
      longitude: -78.5050,
      count: 5,
    );

    expect(closest.map((b) => b.id), ['centro']);
  });
}
