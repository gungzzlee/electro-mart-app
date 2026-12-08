import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/admin_user.dart';
import '../../models/order.dart';
import '../../repositories/repository_providers.dart';

final customerSearchQueryProvider = StateProvider<String>((ref) => '');

final allCustomersProvider =
    FutureProvider.autoDispose<List<CustomerProfile>>((ref) async {
  return ref.watch(customerRepositoryProvider).getCustomers();
});

final customersListProvider =
    FutureProvider.autoDispose<List<CustomerProfile>>((ref) async {
  final query = ref.watch(customerSearchQueryProvider);
  return ref
      .watch(customerRepositoryProvider)
      .getCustomers(searchQuery: query);
});

final customerDetailProvider =
    FutureProvider.autoDispose.family<CustomerProfile?, String>(
  (ref, customerId) async {
    return ref.watch(customerRepositoryProvider).getCustomerById(customerId);
  },
);

final customerAddressesProvider =
    FutureProvider.autoDispose.family<List<CustomerAddress>, String>(
  (ref, customerId) async {
    return ref
        .watch(customerRepositoryProvider)
        .getCustomerAddresses(customerId);
  },
);

final customerOrdersProvider =
    FutureProvider.autoDispose.family<List<Order>, String>(
  (ref, customerId) async {
    return ref.watch(orderRepositoryProvider).getOrdersByUserId(customerId);
  },
);

class CustomerActionsController {
  CustomerActionsController(this._ref);

  final Ref _ref;

  Future<CustomerProfile> setCustomerActive({
    required String customerId,
    required bool isActive,
  }) async {
    final updated = await _ref
        .read(customerRepositoryProvider)
        .setCustomerActive(customerId: customerId, isActive: isActive);
    _ref.invalidate(allCustomersProvider);
    _ref.invalidate(customersListProvider);
    _ref.invalidate(customerDetailProvider(customerId));
    return updated;
  }
}

final customerActionsProvider = Provider<CustomerActionsController>((ref) {
  return CustomerActionsController(ref);
});
