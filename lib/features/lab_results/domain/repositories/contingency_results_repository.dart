import 'package:medicalbooking_portal/features/lab_results/domain/entities/contingency_order.dart';

/// Port to the replica's read-only results, served while Azure SQL is down. The patient is the token's account.
abstract interface class ContingencyResultsRepository {
  /// The patient's own orders from the replica, with their validated results.
  Future<List<ContingencyOrder>> ordersOfPatient();
}
