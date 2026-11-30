import 'package:medicalbooking_portal/features/lab_results/domain/entities/contingency_order.dart';
import 'package:medicalbooking_portal/features/lab_results/domain/repositories/contingency_results_repository.dart';

/// The patient's results from the replica, used while the screens are in contingency mode.
class GetContingencyOrders {
  const GetContingencyOrders(this._repository);

  final ContingencyResultsRepository _repository;

  Future<List<ContingencyOrder>> call() => _repository.ordersOfPatient();
}
